# Lab 4.3 — GRC Evidence Pipeline | AWS OIDC + GitHub Actions

**Status:** Technical demonstration executed and evidence committed, December 27, 2026 (US Eastern).  
**Scope:** Federated AWS authentication, plan-time security assessment, automated evidence capture and required pull-request checks. No S3 infrastructure was deployed in either pipeline test.

## Objective

Connect governance requirements to preventive engineering: run the same tests on every in-scope pull request and make the result enforceable at the merge boundary. Preserve audit evidence even when the change fails. This lab reuses the AWS S3 primitive from Lab 2.3 and the local policy gate from Lab 3.4.

## Architecture

```mermaid
flowchart TD
  PR[Same-repository pull request] --> OIDC[GitHub OIDC temporary AWS credentials]
  OIDC --> PLAN[Terraform init validate plan]
  PLAN --> PA[Conftest SC-28 AC-3 CM-6]
  PLAN --> SCAN[tfsec severity gate]
  PA --> EV[Collect plan policy decisions SARIF status]
  SCAN --> EV
  EV --> ART[Upload named evidence and comment]
  PA --> REQ[Required grc-gate status]
  SCAN --> REQ
  REQ --> G{All required checks pass?}
  G -->|Yes| MERGE[Merge permitted]
  G -->|No| BLOCK[Merge blocked]
```

| Component | Configuration |
| --- | --- |
| IAM trust | [main.tf](main.tf): provider, role, read-only policy attachment |
| Workflow | [grc-gate.yml](../../../.github/workflows/grc-gate.yml) |
| Terraform workspace | [compliant-s3](../compliant-s3/) |
| Policy gate | [policy-gate.sh](../../../scripts/policy-gate.sh) and three AWS policy namespaces |
| Scanner | [tfsec configuration](../compliant-s3/.tfsec/config.yml) |
| Branch protection | Main branch; required `grc-gate` status; strict up-to-date checks and administrator enforcement; no second reviewer required for this individual lab |
| Evidence | [Lab 4.3 evidence directory](../../../evidence/lab-4-3/) and GitHub Actions run artifacts |

## AWS identity and trust configuration

Three resources were planned and then successfully created with Terraform: `aws_iam_openid_connect_provider.github`, `aws_iam_role.grc_gate`, and `aws_iam_role_policy_attachment.readonly`. The AWS provider region is us-east-2, matching the lab account restriction; IAM identity objects are account-level resources.

- The OIDC issuer is GitHub Actions, with the audience restricted to AWS STS.
- The trust policy uses exact allowed subject strings for the named repository: its pull-request context and its main-branch ref. Both the legacy name-based and newer immutable owner/repository-ID forms are accepted; the numeric IDs were retrieved using GitHub CLI rather than wildcarded.
- The role `cgep-grc-gate` uses the course's AWS managed `ReadOnlyAccess` policy. Temporary credentials are obtained through OIDC. The role ARN is supplied via the repository variable `AWS_ROLE_ARN`, not an AWS access key or secret key.
- Checkout disables credential persistence. The workflow masks the AWS account ID as supported by the authentication action, and the external-PR guard rejects outsider PRs before checkout/credential configuration in the committed workflow. This guard was not independently exercised with a fork PR. Untrusted external workflows must not be approved.
- The IAM objects remain configured for Lab 4.4. This is a lab-wide read-only role, not production least privilege; its trust is not limited to a single immutable workflow file. The repository became public during this lab.

The first local plan failed with an expired temporary AWS token. Clearing stale exported credentials and exporting renewed CLI credentials resolved it. The plan was reviewed (three additions), and read-only preflight checks confirmed no duplicate provider or role before deployment. The role ARN was set through the Terraform output.

## Workflow behavior and design decisions

The workflow responds to pull requests targeting `main` and supports manual dispatch. The hosted Ubuntu job has a ten-minute timeout. Tooling: Terraform 1.17.3, Conftest 0.71.1, tfsec 1.28.14, Bash and Python 3. GitHub Actions dependencies are pinned by commit SHA. Conftest's download is checked against its SHA-256 digest; the legacy tfsec binary is version-pinned but not checksum-verified in this implementation.

1. Authenticate with AWS through OIDC. No stored long-lived AWS credentials are needed.
2. Initialize and validate Terraform, produce a saved binary plan, human-readable plan text and JSON. The workflow never runs Terraform apply.
3. Reuse the Lab 3.4 gate, including its root-S3 coverage checks and exact AWS namespaces. A nonzero gate status fails the step, after preserving available structured results.
4. Generate the full SARIF scan and enforce a high/critical severity threshold through tfsec's own exit code. The one course-specific exclusion is `aws-s3-encryption-customer-key` because SSE-S3 is accepted in Lab 2.3 until customer-managed key work.
5. Collect plan and step outcomes and upload an artifact even when a trusted run's policy or scanner step fails. Post a short PR comment with the evidence run ID. The artifact setting is 90 days.

The workflow's upload steps include the complete Lab 4.3 evidence directory. Once historical snapshots are committed, later runs can include these files alongside the newly generated outputs. A future refinement should archive current-run files separately to avoid repeated historical artifacts. The tests below refer to the original run artifacts, downloaded before the historical evidence was committed.

## Positive and negative test results

| Test | Passing baseline | Deliberately rejected |
| --- | --- | --- |
| Pull request | [#1](https://github.com/CybersecurityMom/cgep-labs/pull/1), merged | [#2](https://github.com/CybersecurityMom/cgep-labs/pull/2), blocked and later closed |
| Actions run | [52171568186](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52171568186) | [52172029752](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52172029752) |
| Proposed additions | 11 | 11 |
| Primary `block_public_acls` | true | false |
| OIDC / plan | Success / success | Success / success |
| SC-28 | PASS | PASS |
| AC-3 | PASS | FAIL |
| CM-6 | PASS | PASS |
| tfsec | Success at HIGH floor | Failure at HIGH floor |
| Evidence collection and upload | Success | Success despite failed gates |
| Overall job | Success (27 seconds in terminal output) | Failure |
| Merge behavior | Merged into protected main | BLOCKED; never merged |

The intentionally changed resource was `aws_s3_bucket_public_access_block.primary`; the one-line change was made on a separate negative-test branch. Conftest's AC-3 message specifies that all four public-access-block flags must be true. tfsec independently reported `aws-s3-block-public-acls` (HIGH) for the same missing protection. The baseline SARIF also includes a nonblocking `aws-s3-enable-versioning` warning on the separate logging bucket. Thus the baseline has no blocking findings, not zero findings. The red branch was deleted after closing PR #2; its historical PR and run preserve the test. No broken configuration was applied.

The branch-protection API initially returned HTTP 422 when mutually incompatible status-check request fields were supplied together. Retrying with the required context alone succeeded, and the branch reported protected. The green PR merged and the negative PR reported `BLOCKED`, as recorded by GitHub CLI. The user did not attempt to force a merge.

## Control mapping

| Control objective | Implemented check or evidence | Boundary |
| --- | --- | --- |
| CM-3 configuration change control | PR-triggered CI and required status check; blocked negative PR | Only demonstrated for the configured branch and tested change |
| CM-6 configuration settings | Rego required metadata and config checks | Selected taggable resources and tag-key existence only |
| SC-28 protection of information at rest | Matching explicit S3 encryption resource | Plan-time wiring; not runtime verification |
| AC-3 access enforcement | Four public-access-block flags; negative PR and tfsec finding | Not complete IAM or object authorization assessment |
| CA-2 / CA-7 assessment and monitoring | Repeatable checks and workflow history | PR events, not continuous monitoring of all live resources |
| RA-5 vulnerability monitoring and scanning | tfsec Terraform static scan with high-severity gate | Not runtime scanning or exhaustive security analysis |
| AU-9 protection of audit information | Named, downloadable run artifact plus versioned repository snapshot | Unsigned evidence; cryptographic signing and protected storage deferred to Lab 4.4 |

These are course-specific control mappings and evidence observations, not an organizational compliance determination.

## Evidence inventory and reproduction

| Artifact | Passing | Rejected |
| --- | --- | --- |
| Plan text | [plan.txt](../../../evidence/lab-4-3/passing/plan.txt) | [plan.txt](../../../evidence/lab-4-3/rejected/plan.txt) |
| Machine-readable plan | [plan.json](../../../evidence/lab-4-3/passing/plan.json) | [plan.json](../../../evidence/lab-4-3/rejected/plan.json) |
| Policy results | [conftest-results.json](../../../evidence/lab-4-3/passing/conftest-results.json) | [conftest-results.json](../../../evidence/lab-4-3/rejected/conftest-results.json) |
| Static analysis | [tfsec.sarif](../../../evidence/lab-4-3/passing/tfsec.sarif) | [tfsec.sarif](../../../evidence/lab-4-3/rejected/tfsec.sarif) |
| Step outcomes | [run-status.txt](../../../evidence/lab-4-3/passing/run-status.txt) | [run-status.txt](../../../evidence/lab-4-3/rejected/run-status.txt) |

[Merge-state snapshot](../../../evidence/lab-4-3/merge-blocked.json) is the eleventh submitted artifact. The original passing run artifact was 4,445 bytes and the failed run artifact was 4,690 bytes. Both were retrieved with `gh run download`. The archived plans, policy outputs, SARIF and merge-state snapshot were also reviewed from GitHub for this documentation, without rerunning live infrastructure. The saved evidence relates to the original test runs, not the later evidence-submission PR.

To rerun policy decisions without cloud access, use Conftest on the saved positive and negative plan JSON:

```bash
conftest test --policy policies --namespace compliance.ac3_aws evidence/lab-4-3/passing/plan.json
conftest test --policy policies --namespace compliance.ac3_aws evidence/lab-4-3/rejected/plan.json
```

The second command should return a nonzero status. The live PR flow is reproduced by an authorized maintainer using a feature branch, a passing plan-only PR and a separate negative-test PR. Do not apply either S3 plan. Do not weaken the protection rule or bypass required checks.

## Limitations, cost and next steps

- An AWS-managed read-only policy is broader than the least privilege needed for the S3 plan. Scope permissions further before production use; audit the role's use and revoke access when no longer needed.
- The local policy gate has limited root-S3 coverage; nested Terraform projects and additional resource types need their own validated controls. AWS negative integration coverage now includes SC-28 (Lab 3.4) and AC-3 (Lab 4.3), but not a CM-6 CI rejection.
- tfsec is the course's pinned legacy scanner; the run reported a Node.js 20 deprecation warning for older pinned actions running on Node.js 24. They worked in these tests; review supported versions and checksums for future maintenance.
- The OIDC guard, exact-subject conditions, masking and read-only permission are not complete tests of every OIDC or fork-PR scenario. Do not approve or execute an unfamiliar contributor's AWS-connected workflow. Neither test deployed storage or compute infrastructure.
- The private repository was made public in Lab 4.3. A preliminary common-credential-pattern check found no matches in current tracked files before the lab and in the eleven downloaded files; it was not a complete historical secret or privacy audit. Historical infrastructure identifiers remain; never commit credentials, raw working state, or binary plans. Artifacts and logs in a public repository should be considered public.
- Cloud cost and account billing were not independently verified. Three IAM configuration resources are intentionally retained for the next lab; no S3 resources were applied by CI. Use Terraform-managed cleanup and remove the repository role variable if retiring the trust, only after confirming it is not needed by subsequent labs.
- A named artifact provides reproducibility and an execution record, not cryptographic authorship or permanent immutable retention. Lab 4.4 will add signing and vault storage.

## References

- [Official Lab 4.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_03_grc_evidence_pipeline.md)
- [GitHub OIDC reference](https://docs.github.com/en/actions/reference/security/oidc)
- [GitHub protected branches](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches)
- [AWS IAM OIDC role configuration](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_create_for-idp_oidc.html)
- [Evidence submission commit](https://github.com/CybersecurityMom/cgep-labs/commit/03316f1f77dcebd1cc18ab3f3fab2b9aced8b221)
- [Lab 4.4 — Evidence Management & Chain of Custody](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_04_evidence_chain_of_custody.md)
