# Compliance Policy Library | Labs 3.3 and 3.4

**Platforms:** Google Cloud and AWS · **Approach:** Rego, automated tests, Conftest plan-time enforcement · **Status:** Both lab implementations and evidence committed, December 27, 2026.

- [Lab 3.3 — GCP policy development](#lab-33--writing-compliance-policies-in-rego)
- [Lab 3.4 — AWS policies and automated gate](#lab-34--integrating-policy-as-code-with-terraform)

## Lab 3.3 — Writing Compliance Policies in Rego

**Platform:** Google Cloud · **Approach:** Policy as Code (PaC), automated unit testing, plan-only integration testing · **Status:** Executed and evidence committed, December 27, 2026.

## Objective

Translate selected NIST SP 800-53 requirements into executable rules that inspect proposed infrastructure, identify specific configuration deficiencies, and provide actionable feedback before deployment. The exercise builds on the Terraform and cloud control experience in Labs 2.3 and 2.4 and the evidence practices in Lab 2.5.

This is a guided educational implementation with additional before-and-after evidence. It applies software testing methods to governance requirements: define expectations, exercise positive and negative cases, evaluate actual planned configuration, remediate failures, and retain the results.

## Results at a glance

| Metric | Verified from the saved GitHub evidence |
| --- | --- |
| Policy files | 3 |
| Unit tests passed | 8 of 8 |
| Intentional violations detected | 4 of 4 |
| Violations in corrected plan under tested rules | 0 |
| Proposed resources in each plan | 8 |
| Cloud resources applied | None (plan-only workflow) |

The term "PASS" describes a test meeting its expected result. A successful negative test therefore means a bad configuration was detected. An empty deny set means no violation was found by these particular rules; it is not a formal determination of NIST compliance.

## Test environment

| Component | Observed version or setting |
| --- | --- |
| OPA | 1.23.3 |
| Rego | v1 |
| Platform | darwin/arm64 |
| Terraform | 1.17.3 |
| Google provider version constraint | ~> 5.0 |
| GCP region | us-central1 |
| Execution | Terraform plan and OPA evaluation only |

See [opa-version.txt](../evidence/lab-3-3/opa-version.txt) for the recorded tool version. Both saved plans record the Terraform version and the resource-change actions.

## Architecture

```mermaid
flowchart LR
  A[Original Terraform fixture] --> B[Plan JSON]
  C[Corrected Terraform fixture] --> D[Plan JSON]
  E[Synthetic positive and negative inputs] --> F[OPA unit tests]
  B --> G[SC-28, AC-3, CM-6 policies]
  D --> G
  G --> H[Original: four deny messages]
  G --> I[Corrected: empty deny sets]
  F --> J[GitHub evidence]
  H --> J
  I --> J
```

The OPA rules consume the plan's `planned_values.root_module.resources` and, for specified resource types, its immediate child modules. Each relevant deny message identifies the control and offending resource address. Policies have metadata describing control ID, framework, severity, and remediation.

## Policy catalog

| Control | File / package | Severity | Rule and remediation |
| --- | --- | --- | --- |
| SC-28 — Protection of information at rest | [sc28_encryption.rego](sc28_encryption.rego) · `compliance.sc28` | High | Require a GCS encryption block with a nonempty/non-null key when known; add a customer-managed KMS key reference where missing |
| AC-3 — Access enforcement | [ac3_no_public.rego](ac3_no_public.rego) · `compliance.ac3` | Critical | Require uniform bucket access and enforced public access prevention; deny exact management ports 22/3389 for listed public IPv4 source values; restrict access and narrow firewall sources |
| CM-6 — Configuration settings | [cm6_required_tags.rego](cm6_required_tags.rego) · `compliance.cm6` | Medium | Require project, environment, managed_by and compliance_scope labels on supported resources; add missing label keys |

The severity values follow the course policy metadata, not a formal risk-rating assessment for a real organization. See the [AWS catalog](#aws-policy-catalog) for the three additional Lab 3.4 policies.

### How the policies decide

**SC-28:** Checks Google Cloud Storage buckets at the root and immediate child-module levels. An omitted or empty encryption block is denied. An explicitly empty or null key is also denied. Because a planned KMS key ID may be unknown until apply, a nonempty block with an omitted key field is accepted provisionally. This does not independently verify the key reference or prove actual customer-managed encryption.

**AC-3:** Both bucket settings must match the baseline. The firewall check examines root-level ingress rules with source values 0.0.0.0/0 or the literal wildcard and exact ports 22 or 3389. The tested example is SSH on port 22. This is a narrow access configuration check, not an evaluation of IAM authorization or actual network reachability.

**CM-6:** Computes the set of provided label keys, subtracts it from the required set, and reports missing keys. The rule targets storage buckets, compute instances and compute disks at the root and immediate child-module levels. It does not validate the label values or cover every possible taggable resource.

## Unit test coverage

| Test | Expected behavior | Observed |
| --- | --- | --- |
| SC28-01 — test_compliant_passes | Bucket with a CMEK reference produces no deny | PASS |
| SC28-02 — test_noncompliant_fails | Missing CMEK produces SC-28 finding naming the resource | PASS |
| AC3-01 — test_compliant_bucket_passes | Baseline bucket produces no deny | PASS |
| AC3-02 — test_public_bucket_fails | Insufficient access restrictions produce AC-3 finding | PASS |
| AC3-03 — test_open_management_port_fails | Public ingress on port 22 produces AC-3 finding | PASS |
| CM6-01 — test_complete_passes | All four required label keys produce no deny | PASS |
| CM6-02 — test_partial_fails | Incomplete label set produces CM-6 finding | PASS |
| CM6-03 — test_no_labels_fail | Omitted label map produces CM-6 finding | PASS |

All eight results are available in the machine-readable [OPA test evidence](../evidence/lab-3-3/opa-test-results.json). No failure, error or skipped-test fields were present in the eight recorded results. The tests verify selected expected messages and quiet behavior on compliant examples; they do not test every possible policy input or edge case.

## Plan-level integration testing

The lab retains two separate fixtures so that the original deficiencies and corrected configuration can both be reproduced. Each proposes eight resources: four GCS buckets, a Cloud KMS key ring and key, a compute network and firewall rule. None were applied.

| Fixture | Source | Recorded plan | Recorded findings |
| --- | --- | --- | --- |
| Original | [main.tf](../terraform/primitives/policy-fixture/main.tf) | [Noncompliant plan](../evidence/lab-3-3/noncompliant-plan.json) | [Noncompliant results](../evidence/lab-3-3/noncompliant-results.json) |
| Remediated | [main.tf](../terraform/primitives/policy-fixture-remediated/main.tf) | [Remediated plan](../evidence/lab-3-3/remediated-plan.json) | [Remediated results](../evidence/lab-3-3/remediated-results.json) |

The saved plan evidence describes proposed creations, not existing cloud resources. The deliberately insecure original fixture is for evaluation only and must not be applied. The corrected fixture also remains plan-only.

### Before-and-after findings

| Resource address | Control | Original finding | Remediation |
| --- | --- | --- | --- |
| google_storage_bucket.bad_no_cmek | SC-28 | Encryption block omitted | Added default KMS key reference |
| google_storage_bucket.bad_public | AC-3 | Uniform access false; public access prevention inherited | Set uniform access true and prevention enforced |
| google_storage_bucket.bad_no_labels | CM-6 | Four required labels absent | Added project, environment, managed_by, compliance_scope |
| google_compute_firewall.open_ssh | AC-3 | Ingress SSH on port 22 from 0.0.0.0/0 | Changed to illustrative private source 10.0.0.0/24 |

The corrected SSH source is a test value, not an approved production management network. The original course guide's remediation list explicitly corrects the three bucket findings; this implementation also corrects the public firewall finding so that all four findings clear. The original resource names are retained for address-level comparison. The baseline bucket produced no finding from any of the three policies.

| Rule | Original | Remediated |
| --- | ---: | ---: |
| SC-28 | 1 | 0 |
| AC-3 | 2 | 0 |
| CM-6 | 1 | 0 |
| **Total** | **4** | **0** |

The exact corrected evaluation output was:

```json
{
  "AC-3": [],
  "CM-6": [],
  "SC-28": []
}
```

No cloud state was created or used for this assessment, and no runtime configuration or encryption was independently verified.

## Reproduce from committed evidence

From the repository root, with OPA installed:

```bash
opa version
opa check policies/
opa test -v policies/
```

Evaluate the original plan:

```bash
opa eval -d policies \
  -i evidence/lab-3-3/noncompliant-plan.json \
  --format pretty \
  '{"SC-28": data.compliance.sc28.deny, "AC-3": data.compliance.ac3.deny, "CM-6": data.compliance.cm6.deny}'
```

Evaluate the corrected plan:

```bash
opa eval -d policies \
  -i evidence/lab-3-3/remediated-plan.json \
  --format pretty \
  '{"SC-28": data.compliance.sc28.deny, "AC-3": data.compliance.ac3.deny, "CM-6": data.compliance.cm6.deny}'
```

These checks need neither a live cloud deployment nor a new Terraform plan. To reproduce the plans themselves, use an authorized GCP project and working ADC, initialize the relevant fixture, and run `terraform plan -out=tfplan -var="gcp_project=YOUR_PROJECT_ID"` followed by `terraform show -json tfplan`. Keep fresh results separate from the historical evidence. **Never apply either fixture.**

An OPA evaluation command returning exit status zero does not by itself mean the deny sets are empty. Lab 3.4 introduces a local Conftest enforcement gate using the AWS policy variants documented below.

## Evidence inventory

| Artifact | Purpose |
| --- | --- |
| [opa-version.txt](../evidence/lab-3-3/opa-version.txt) | Tool version and platform |
| [opa-test-results.json](../evidence/lab-3-3/opa-test-results.json) | Machine-readable unit-test outcomes |
| [noncompliant-plan.json](../evidence/lab-3-3/noncompliant-plan.json) | Original planned configuration with intentional defects |
| [noncompliant-results.json](../evidence/lab-3-3/noncompliant-results.json) | Four identified control findings |
| [remediated-plan.json](../evidence/lab-3-3/remediated-plan.json) | Corrected planned configuration |
| [remediated-results.json](../evidence/lab-3-3/remediated-results.json) | Empty deny sets for all three policies |

The evidence was generated during the lab and committed before README drafting. The saved JSON results and both plans were reviewed independently through GitHub for the documentation update; the local OPA tests were not rerun remotely.

## Troubleshooting and engineering lessons

- When the lab was scaffolded, testing the entire policy directory produced four empty-module parse errors because the other policies and tests were still blank. The completed SC-28 files were tested in isolation first; after writing the remaining four files, the entire eight-test suite passed.
- Terraform key references can be unknown at plan time. The policy's provisional acceptance avoids incorrectly denying the tested plan solely because the key ID is omitted, but it must not be interpreted as proof of deployed CMEK.
- A successful unit test checks whether the policy matches the expected decision. It does not guarantee exhaustive coverage.
- The two-fixture approach preserves the original negative case and the fixed plan without changing historical outputs or deploying insecure test infrastructure.
- Since the lab never applied either plan, there was no lab infrastructure to tear down. Plan JSON may contain project identifiers and configuration data. The repository was private during this lab and was made public during Lab 4.3; review evidence before sharing.

## Limitations and extension opportunities

- The rules inspect root resources and, where implemented, only immediate child modules; they do not recursively inspect arbitrary module nesting. Root-level firewall rules are the only firewall resources currently assessed.
- SC-28 accepts an encryption block with an omitted key field (such as [{}]); it does not differentiate all unknown, intentionally missing, or invalid keys. Stronger enforcement should check configuration references and unknown-value metadata, then verify the actual key after deployment.
- The AC-3 firewall policy checks literal public IPv4 source values and exact string management ports. It does not handle port ranges, missing/all ports, all-protocol exposure, IPv6 public ranges, every source-selector pattern, or a complete network security assessment. Port 3389 is in the rule but was not separately tested. No allowed private firewall unit fixture was added; the corrected real plan provides the negative-to-clean comparison.
- CM-6 validates label keys, not correctness or nonemptiness of values. Compute-instance and compute-disk branches are defined but not separately exercised in the committed unit fixtures.
- A missing, malformed or incomplete plan may omit resources rather than return violations. A future gate should validate the plan schema and fail closed on evaluation errors or unsupported input, rather than treating an empty result as proof of compliance.
- Deny messages identify controls and resources; the course remediation guidance is captured in policy metadata and this README. Detailed per-message remediation and nested-policy coverage are opportunities for extension.
- The scope is plan-time assessment; no real network, bucket or KMS resources were created, and no complete NIST SP 800-53 assessment or cloud cost verification was performed.

## References

- [Official GRC Engineering Club Lab 3.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_03_writing_compliance_policies_rego.md)
- [Open Policy Agent documentation](https://www.openpolicyagent.org/docs/)
- [Repository overview](../README.md)
- [Implementation and evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/9b26b9746dc5e4c5a961bfd844e1f95040e512eb)

---

## Lab 3.4 — Integrating Policy-as-Code with Terraform

**Platform:** AWS S3 · **Approach:** Terraform plan assessment, Conftest and automated negative testing · **Status:** Executed and evidence committed, December 27, 2026.

### Objective

Turn advisory policy evaluation into a decision that a deployment workflow can act on. A policy gate must reject a demonstrably deficient plan rather than merely print a finding. This builds on the deploy-and-verify experience of Lab 2.3 and the Rego testing of Lab 3.3.

The AWS policies cover selected requirements mapped to SC-28, AC-3 and CM-6. All six Rego files (three GCP and three AWS) coexist in the policy library with separate namespaces. The wrapper calls the AWS namespaces explicitly so a GCP-only evaluation cannot be confused with meaningful AWS coverage.

### Results at a glance

| Metric | Verified from submitted artifacts and terminal results |
| --- | --- |
| AWS policy files added | 3 |
| Existing GCP unit tests rerun | 8/8 passed |
| Positive plan | 11 proposed creations, two S3 buckets, no policy failures |
| Negative plan | 10 proposed creations, two S3 buckets, one SC-28 failure |
| Gate exit status | Baseline: 0; broken: 1 |
| Evidence artifacts | 8 |
| Cloud resources deployed | None (plan only) |
| GitHub merge/CI enforcement | Not implemented or tested in this lab |

### Test environment

| Component | Recorded setting |
| --- | --- |
| Terraform | 1.17.3 |
| Conftest | 0.71.1 |
| OPA embedded in Conftest | 1.21.1 |
| Rego syntax | v1 |
| Local environment | Apple Silicon Mac, zsh, Bash, Python 3 |
| AWS region | us-east-2 |
| Source | [Lab 2.3 compliant S3 primitive](../terraform/primitives/compliant-s3/) |

The version file records the Conftest-embedded OPA engine; it is distinct from the standalone OPA installation used for prior unit tests.

### AWS policy catalog

| Control | File / namespace | Severity | Enforcement and remediation |
| --- | --- | --- | --- |
| SC-28 — Protection of information at rest | [sc28_encryption_aws.rego](sc28_encryption_aws.rego) · `compliance.sc28_aws` | High | Each root-level S3 bucket must have a server-side encryption configuration referring to that bucket; restore the matching encryption resource if absent |
| AC-3 — Access enforcement | [ac3_no_public_aws.rego](ac3_no_public_aws.rego) · `compliance.ac3_aws` | Critical | Each root-level S3 bucket must have a matching public access block and all four planned public-access restriction flags must be true |
| CM-6 — Configuration settings | [cm6_required_tags_aws.rego](cm6_required_tags_aws.rego) · `compliance.cm6_aws` | Medium | Supported planned AWS resources must have Project, Environment, ManagedBy and ComplianceScope tag keys, directly or through provider defaults |

**SC-28:** Uses the Terraform configuration resource graph and references, rather than comparing unknown bucket IDs at plan time. A corresponding encryption resource must refer to the intended bucket. The rule checks the explicit configuration's presence and connection; it does not validate the selected algorithm, key, completion of deployment or encryption on stored objects.

**AC-3:** Finds a matching public-access-block resource through the configuration references, then looks up its planned values. Requires `block_public_acls`, `block_public_policy`, `ignore_public_acls` and `restrict_public_buckets` to be true. This is a planned bucket configuration check, not a comprehensive test of IAM, policies or actual access.

**CM-6:** Reads `tags_all` where available and otherwise `tags`; computes missing required keys. Resource types defined by the policy include S3 buckets, DynamoDB tables, Lambda functions, KMS keys and CloudTrail. The tested plan contains only S3 buckets among these types; the other branches have not been separately exercised. Tag values are not validated.

### Why platform-specific coverage matters

Before introducing the AWS policies, Conftest evaluated the three existing GCP namespaces against the AWS plan. Each reported passing tests and zero failures. Yet the plan contained zero Google Cloud resources. The passing test counts therefore did **not** demonstrate that AWS encryption, access restrictions or metadata were enforced.

The [original transcript](../evidence/lab-3-4/gcp-on-aws.txt) preserves this coverage gap. The wrapper now explicitly checks matching, nonempty root-level S3 resource sets and runs each AWS namespace, reducing the risk of a vacuous pass within this lab's defined scope.

### Gate architecture

```mermaid
flowchart TD
  A[Saved Terraform plan] --> B[Fresh JSON export]
  B --> C{Supported root S3 coverage?}
  C -->|No| F[Reject]
  C -->|Yes| D[Conftest: three AWS namespaces]
  D --> E[Validate and retain JSON decisions]
  E --> G{All checks succeed?}
  G -->|Yes| H[Exit 0: accept]
  G -->|No| F
```

The [gate script](../scripts/policy-gate.sh) uses Bash strict mode, checks for a saved `tfplan`, creates a temporary working directory, and regenerates the JSON rather than trusting a previously exported file. Its Python preflight rejects errored plans, nested module structures, empty S3 coverage, and differing configured/planned bucket address sets. It runs all three namespaces, records their output, rejects nonzero Conftest status, verifies each result is a nonempty JSON list with the expected namespace, and saves the combined output to `evidence/lab-3-4/conftest-results.json`. The caller preserves separate positive and negative results.

Missing plan or unknown argument returns 2; a recorded Conftest rejection returns 1. Other script/tool/parser failures also stop the gate with nonzero status. A caller must honor this status to prevent apply or merge. This is a local script, not a GitHub required status check.

### Positive and negative test design

The baseline was the original Lab 2.3 Terraform primitive. A temporary copy was modified to remove `aws_s3_bucket_server_side_encryption_configuration.primary` and its dependent encryption output, leaving the main source unchanged. The two plans retained the same bucket addresses and public-access-block settings and required tag keys. The baseline plan proposed 11 creations; the negative plan proposed 10. Neither plan was applied.

| Test ID | Scenario | Expected | Observed |
| --- | --- | --- | --- |
| GATE-01 | Run three GCP namespaces on an AWS plan | No applicable GCP resources, no meaningful AWS coverage | Zero failures; coverage gap demonstrated |
| GATE-02 | Baseline AWS plan | Three namespaces pass, exit 0 | PASS |
| GATE-03 | Remove only primary encryption configuration (and dependent output) | SC-28 rejects; AC-3 and CM-6 pass; exit 1 | PASS — expected rejection |
| GATE-04 | Re-read saved positive and negative JSON evidence | Expected namespace set, exactly one targeted negative finding, no exceptions | PASS |
| GATE-05 | Rerun existing Rego unit suite | 8 passing GCP tests | PASS |

The broken plan findings specifically identify `aws_s3_bucket.primary` and the remediation to add a matching server-side encryption configuration. The logging bucket's encryption configuration remains present. The saved negative result contains one SC-28 failure and one success in each of the other two namespaces. The saved positive result contains one success per namespace, not a count of individually tested buckets.

### Reproduce from committed evidence — no cloud deployment

From the repo root, with OPA and Conftest installed:

```bash
opa test -v policies/
conftest --version

for ns in compliance.sc28_aws compliance.ac3_aws compliance.cm6_aws; do
  conftest test --policy policies --namespace "$ns" evidence/lab-3-4/compliant-plan.json
done

conftest test --policy policies --namespace compliance.sc28_aws evidence/lab-3-4/broken-plan.json
```

The final command is expected to fail. These read-only evaluations use the archived JSON rather than creating cloud resources.

To exercise the full wrapper, generate a fresh plan in an authorized lab workspace with working temporary AWS credentials. Use a separate output directory or preserve historical evidence before running, because the script writes to the Lab 3.4 evidence directory. Run from the repository root:

```bash
terraform -chdir=terraform/primitives/compliant-s3 init
terraform -chdir=terraform/primitives/compliant-s3 plan -out=tfplan \
  -var="project_name=cgep-lab" -var="environment=dev"
bash scripts/policy-gate.sh --workspace terraform/primitives/compliant-s3
```

The AWS provider in this lab uses us-east-2 due to account restrictions. The locally used AWS browser-login credentials may need to be exported for the provider to recognize them. Never commit credential exports, binary plans or private state. Do not apply either plan for this lab.

### Evidence inventory

| Artifact | Purpose |
| --- | --- |
| [compliant-plan.json](../evidence/lab-3-4/compliant-plan.json) | Accepted source plan with 11 planned creations |
| [broken-plan.json](../evidence/lab-3-4/broken-plan.json) | Negative fixture plan with 10 planned creations |
| [conftest-pass.json](../evidence/lab-3-4/conftest-pass.json) | Three successful namespace decisions |
| [conftest-fail.json](../evidence/lab-3-4/conftest-fail.json) | Targeted SC-28 failure and two successful decisions |
| [gate-verification.txt](../evidence/lab-3-4/gate-verification.txt) | Saved local evidence validation |
| [gcp-on-aws.txt](../evidence/lab-3-4/gcp-on-aws.txt) | Cross-platform coverage demonstration |
| [conftest-version.txt](../evidence/lab-3-4/conftest-version.txt) | Conftest and embedded OPA versions |
| [opa-test-results.json](../evidence/lab-3-4/opa-test-results.json) | Existing eight Rego unit-test outcomes |

The submitted source, both plans and policy outcomes were reviewed on GitHub before this documentation update. The local tool runs were not independently repeated remotely. The historical result paths identify where the tests ran; they are not required to rerun Conftest on the archived JSON.

### Limitations and next engineering steps

- The gate's coverage guard deliberately rejects nested modules and requires matching root-level S3 bucket addresses. It is not a general evaluator for arbitrary Terraform projects or resource instances.
- SC-28 checks configuration references, not encryption algorithms or actual runtime settings. AC-3 does not assess every authorization path, while CM-6 checks keys rather than values.
- The negative integration test exercises only SC-28. AC-3 and CM-6 passed both plans; dedicated AWS negative unit fixtures and tests for malformed, unsupported or empty input remain valuable future work. The eight existing unit tests are GCP tests, not AWS unit-test coverage.
- The wrapper relies on Conftest status and checks its JSON structure and namespace. It does not explicitly elevate warnings to failures, require a particular positive success count, or verify all possible output schemas. The basic guard and the targeted negative test are not a proof of fail-closed behavior for every possible input.
- No branch-protection rule, GitHub Actions workflow or actual blocked merge was implemented in Lab 3.4. The local exit code is the interface used by Lab 4.3's subsequent CI workflow.
- Neither plan was applied. No runtime encryption, access or tag behavior was verified by this lab, and no full NIST compliance assertion is made.

### References

- [Official GRC Engineering Club Lab 3.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_04_integrating_pac_with_terraform.md)
- [Conftest documentation](https://www.conftest.dev/)
- [Open Policy Agent documentation](https://www.openpolicyagent.org/docs/)
- [Implementation and evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/673c64b41346561b6954481f96b2135614d3a155)

## Lab 4.3 integration — Required CI check

The [GitHub Actions pipeline](../.github/workflows/grc-gate.yml) now invokes the same AWS policy gate and copies its result into the run's evidence directory. The 11-resource baseline plan passed all three AWS namespaces and merged in [PR #1](https://github.com/CybersecurityMom/cgep-labs/pull/1). A separate 11-resource plan changed only the primary bucket's `block_public_acls` to false. Conftest rejected AC-3 while SC-28 and CM-6 passed; tfsec independently raised a high-severity finding. The protected `main` branch reported BLOCKED on [PR #2](https://github.com/CybersecurityMom/cgep-labs/pull/2), which was closed without merging. Both runs uploaded evidence.

This adds a targeted AC-3 integration negative test to Lab 3.4's SC-28 negative test. It does not add AWS-specific Rego unit tests or demonstrate a CM-6 rejection in CI. The full SARIF also retains a nonblocking versioning warning for the logging bucket; the high-severity gate is not a finding-free assertion.

[Pipeline documentation](../terraform/primitives/oidc-trust/README.md) · [Passing results](../evidence/lab-4-3/passing/conftest-results.json) · [Rejected results](../evidence/lab-4-3/rejected/conftest-results.json) · [Merge-blocked evidence](../evidence/lab-4-3/merge-blocked.json).

Next: [Lab 4.4 — Evidence Management & Chain of Custody](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_04_evidence_chain_of_custody.md).
