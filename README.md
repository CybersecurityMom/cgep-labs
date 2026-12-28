# CGE-P Labs | Compliance-as-Code Portfolio

**Aqueelah Emanuel · CybersecurityMom**

Hands-on GRC engineering coursework through the [GRC Engineering Club](https://github.com/GRCEngClub/cgep-labs). This repository documents my practical work toward the CGE-P practitioner certification, using infrastructure-as-code, cloud-native security controls, reproducible tests, and machine-readable compliance evidence.

My background in cybersecurity, federal information security, NIST control documentation, software testing, and technical writing informs this work. The goal is to connect traditional governance, risk, and compliance activities with engineering practices that implement, verify, and document controls directly in cloud environments.

## Progress

Status as of December 27, 2026 (US Eastern time). These are self-reported lab milestones, not an instructor's grading determination or a claim that certification has been earned.

| Lab | Focus | Status | Artifacts |
| --- | --- | --- | --- |
| Setup | Local development environment, Git, GitHub, cloud CLI tools | Complete | [Repository structure](#repository-structure) |
| 2.3 | First compliant resource — AWS S3 | Executed, verified, cleaned up | [Lab documentation](terraform/primitives/compliant-s3/README.md) · [Evidence](evidence/lab-2-3/) |
| 2.4 | Reusable compliance module — Google Cloud Storage and KMS | Development deployed and cleaned up; production plan and negative test completed | [Lab documentation](terraform/modules/compliant-gcs-bucket/README.md) · [Evidence](evidence/lab-2-4/) |
| 2.5 | Infrastructure-as-code as compliance evidence — AWS S3 Object Lock | Executed, integrity verified, deletion protection tested, cleaned up | [Lab documentation](terraform/primitives/evidence-vault/README.md) · [Evidence](evidence/lab-2-5/) |
| 3.3 | Writing compliance policies in Rego — GCP Terraform plans | Complete: 8/8 unit tests, four violations detected, zero after remediation; plan only | [Policy documentation](policies/README.md) · [Evidence](evidence/lab-3-3/) |
| 3.4 | Integrating policy-as-code with Terraform — AWS | Complete: three checks passed on baseline; intentional encryption defect rejected; plan only | [Policy gate documentation](policies/README.md#lab-34--integrating-policy-as-code-with-terraform) · [Evidence](evidence/lab-3-4/) |
| 4.3 | Building a GRC evidence pipeline — AWS OIDC and GitHub Actions | Executed: passing PR merged, failing PR blocked and closed; evidence retained | [Pipeline documentation](terraform/primitives/oidc-trust/README.md) · [Evidence](evidence/lab-4-3/) |
| 4.4 | Evidence management and chain of custody | Executed: signed upload succeeded, exact versions verified, local tamper rejected | [Writeup](WRITEUP.md#lab-44--evidence-management-and-chain-of-custody) · [Evidence](evidence/lab-4-4/) |
| 5.2 | AWS security services baseline | Partially completed: CloudTrail deployed, verified and destroyed; Security Hub blocked by SCP | [Lab documentation](terraform/baselines/aws/README.md) · [Evidence](evidence/lab-5-2/) |
| 5.4 | GCP security services baseline | Partially completed: keyless GitHub federation and three audit configurations verified; Organization Policy permissions unavailable; cleanup verified | [Lab documentation](terraform/baselines/gcp/README.md) · [Evidence](evidence/lab-5-4/) |
| 6.1 | OSCAL — machine-readable controls and evidence | Executed: validated component and profile, resolved catalog, verified signed evidence chain | [OSCAL documentation](oscal/README.md) · [Evidence](evidence/lab-6-1/) |
| Chapter 7 | Capstone | Next | Not yet implemented |

## What has been demonstrated

- **Multi-cloud Infrastructure as Code (IaC):** deployed a standalone AWS S3 configuration and a reusable Google Cloud Terraform module in real lab accounts.
- **Security by configuration:** encoded encryption, public access restrictions, key management, retention, versioning, logging configuration, and consistent resource metadata.
- **Preventive control testing:** demonstrated that a production storage configuration with an insufficient retention period is rejected before deployment, and that a protected evidence object cannot be deleted without the authorized governance bypass.
- **Independent verification:** queried AWS and Google Cloud APIs through their CLIs to compare actual resource settings with Terraform configuration and outputs.
- **Evidence collection:** preserved Terraform plan/state exports, a structured module attestation, a production plan, independent GCP verification and cleanup records, and a version-specific AWS evidence receipt, retention response, negative-test transcript, and hash verification.
- **Evidence integrity and chain of custody:** automated capture of four workspace artifacts, created a SHA-256 manifest, uploaded a versioned bundle into an Object Lock vault, and independently downloaded and verified the exact version before teardown.
- **Policy-as-code and remediation testing:** evaluated real Terraform JSON plans against three NIST-mapped Rego policies, recorded eight passing unit tests, detected four intentional violations, and verified zero findings after correcting the same resource addresses in a separate fixture.
- **Fail-closed plan-time enforcement:** extended the policy library with three AWS rules and a Bash/Conftest gate. Demonstrated that the valid S3 plan exits successfully while an otherwise comparable plan lacking its primary encryption configuration is rejected with exit code 1. Validated the saved gate decisions and preserved the input plans.
- **Continuous compliance enforcement:** provisioned AWS OIDC federation for GitHub Actions, ran Terraform plans and two automated scanners in CI, retained evidence for both outcomes, and demonstrated a real branch-protection block on a deliberately deficient access-control change. No S3 resources were applied in the pipeline.
- **Signed chain of custody:** signed the CI evidence bundle using GitHub OIDC and Cosign, persisted four versioned objects in a governed S3 vault, verified the exact workflow identity and signed execution metadata, and independently rejected a locally altered bundle.
- **Cloud-native audit baseline:** deployed and verified management-event logging across regions, log-file validation configuration and an encrypted, non-public log destination. Detected and respected an account-level service-control-policy restriction instead of representing unavailable Security Hub findings as evidence.
- **Cross-cloud workload identity:** verified live GitHub OIDC federation to Google Cloud with zero user-managed service account keys, a repository-scoped trust condition, and successful read-only API access. Resolved an immutable subject mismatch without loosening trust; independently verified nine audit-log configuration combinations across three GCP services.
- **Machine-readable control documentation:** authored and validated an OSCAL component and NIST control profile, resolved the catalog, and verified the exact signed evidence bundle referenced by the control narratives. This connects compliance documentation to independently verifiable engineering artifacts.
- **Operational accountability:** investigated authentication failures, accommodated account region restrictions, reviewed cloud resource lifecycle behavior, and verified teardown rather than relying solely on Terraform's success message.

Across Labs 2.3–2.5, Terraform reported **33 resource creation and destruction events of each type** (11 in Lab 2.3, four in Lab 2.4, and 18 in Lab 2.5, including 11 recreated Lab 2.3 resources and seven evidence-vault resources). These counts include configuration objects and random identifiers, not distinct cloud services. GCP deletion has asynchronous lifecycle states described below. Both AWS workspaces were verified empty at the end of Lab 2.5. Labs 3.3 and 3.4 generated two eight-resource GCP plans and two AWS plans (11 and 10 proposed creations), respectively, without applying them. They add no deployed resources to these counts. Lab 4.3 provisioned three additional IAM configuration resources (provider, role and policy attachment), which remain configured for subsequent work. Both Lab 4.3 test pipeline runs planned 11 additions but did not apply them. Lab 4.4 recreated seven evidence-vault resources and retained the live vault and IAM role for subsequent labs; its successful PR pipeline also produced a plan without applying the source infrastructure.

## Repository structure

```text
cgep-labs/
├── README.md
├── WRITEUP.md                     # Lab 4.4: chain of custody and control mappings
├── .gitignore
├── .github/workflows/
│   ├── grc-gate.yml                # Labs 4.3–4.4: policy gate and signed evidence
│   └── gcp-wif-demo.yml            # Lab 5.4: keyless GitHub-to-GCP proof
├── terraform/
│   ├── primitives/
│   │   ├── compliant-s3/             # Lab 2.3: AWS data + logging buckets
│   │   ├── compliant-gcs/            # Lab 2.4: development consumer
│   │   ├── compliant-gcs-prod/       # Lab 2.4: production plan only
│   │   ├── compliant-gcs-negative/   # Lab 2.4: rejected production configuration
│   │   ├── evidence-vault/           # Lab 2.5: protected evidence storage
│   │   ├── policy-fixture/           # Lab 3.3: intentionally flawed plan-only fixture
│   │   ├── policy-fixture-remediated/ # Lab 3.3: corrected plan-only fixture
│   │   └── oidc-trust/               # Lab 4.3: GitHub federated IAM role
│   ├── modules/
│   │   └── compliant-gcs-bucket/    # Shared GCS/KMS compliance module
│   └── baselines/
│       ├── aws/                    # Lab 5.2: CloudTrail / Security Hub baseline
│       └── gcp/                    # Lab 5.4: WIF, audit logging, optional Org Policy
├── policies/
│   ├── README.md
│   ├── sc28_encryption.rego
│   ├── ac3_no_public.rego
│   ├── cm6_required_tags.rego
│   ├── sc28_encryption_aws.rego
│   ├── ac3_no_public_aws.rego
│   ├── cm6_required_tags_aws.rego
│   └── tests/                      # Eight Rego unit tests
├── scripts/
│   ├── capture-evidence.sh          # Lab 2.5: bundle, hash, upload, receipt
│   ├── policy-gate.sh               # Lab 3.4: Conftest plan-time gate
│   ├── sign-evidence.sh             # Lab 4.4: keyless sign and upload
│   ├── verify-evidence.sh           # Lab 4.4: version-specific verification
│   ├── build-oscal.py               # Lab 6.1: generate OSCAL from actual receipt
│   └── check-oscal-links.py         # Lab 6.1: resolved controls and link cross-check
├── oscal/
│   ├── README.md
│   ├── components/compliant-s3.json
│   ├── profiles/cge-p-minimum.json
│   └── catalogs/cge-p-minimum-resolved.json
└── evidence/
    ├── lab-2-3/
    │   ├── plan.json
    │   └── state.json
    ├── lab-2-4/
    │   ├── plan.json
    │   ├── attestation.json
    │   ├── verification.txt
    │   ├── production-plan.txt
    │   └── cleanup.txt
    ├── lab-2-5/
    │   ├── receipt.json
    │   ├── retention.json
    │   ├── deletion-test.txt
    │   ├── object-metadata.json
    │   ├── integrity-verification.txt
    │   └── cleanup.txt
    ├── lab-3-3/
    │   ├── noncompliant-plan.json
    │   ├── noncompliant-results.json
    │   ├── remediated-plan.json
    │   ├── remediated-results.json
    │   ├── opa-test-results.json
    │   └── opa-version.txt
    ├── lab-3-4/
    │   ├── compliant-plan.json
    │   ├── broken-plan.json
    │   ├── conftest-pass.json
    │   ├── conftest-fail.json
    │   ├── conftest-version.txt
    │   ├── gate-verification.txt
    │   ├── gcp-on-aws.txt
    │   └── opa-test-results.json
    ├── lab-4-3/
    │   ├── passing/                 # Five passing-run files
    │   ├── rejected/                # Five rejected-run files
    │   └── merge-blocked.json       # GitHub merge state and failed check
    ├── lab-4-4/
    │   ├── receipt.json             # Exact bundle, hash and signature versions
    │   ├── receipt-version.txt      # Exact receipt version
    │   ├── verification.txt        # Successful independent verification
    │   └── tamper-test.txt          # Expected rejection of changed bytes
    ├── lab-5-2/
    │   ├── cloudtrail-config.json
    │   ├── cloudtrail-status.json
    │   ├── cloudtrail-selectors.json
    │   ├── bucket-access.json
    │   ├── bucket-encryption.json
    │   ├── securityhub-restriction.json
    │   ├── plan-summary.json
    │   └── cleanup.txt
    ├── lab-5-4/
    │   ├── iam-policy.json
    │   ├── wif-provider.json
    │   ├── wif-demo.json
    │   ├── user-managed-key-count.txt
    │   ├── org-policy-permissions.json
    │   └── cleanup.txt
    └── lab-6-1/
        ├── receipt.json
        ├── receipt-version.txt
        ├── trestle-validate.txt
        ├── chain-verification.txt
        └── resolution.json
```

A primitive is a standalone Terraform deployment. A module is reusable infrastructure consumed by other configurations. Separating source code from evidence makes it possible to review both the intended configuration and the recorded outcomes.

## Lab 2.3 — First compliant AWS resource

The AWS primitive creates a data bucket and a separate access-log destination. Both have explicit AES256 encryption and public access restrictions; the primary bucket also has versioning and access logging configured. Provider-level tags establish common resource metadata.

| Evidence | Observed outcome |
| --- | --- |
| Terraform validation and plan | Valid configuration; 11 additions |
| Terraform apply | 11 resources successfully added |
| Independent AWS CLI checks | Primary encryption AES256; versioning enabled; all four public-access-block flags enabled; logging pointed to the separate log bucket |
| Cleanup | 11 resources destroyed; subsequent lab-bucket listing was empty |

[Implementation and reproduction notes](terraform/primitives/compliant-s3/README.md) · [Plan JSON](evidence/lab-2-3/plan.json) · [State JSON](evidence/lab-2-3/state.json) · [Implementation/evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/4e7160161b018292bff07cd821f483886d14d3a6)

## Lab 2.4 — Terraform modules for compliance

A shared GCS module defines a baseline that consumers cannot disable through its exposed inputs: customer-managed encryption key (CMEK), 90-day key rotation, uniform bucket access, public access prevention, versioning, and required labels. Retention inputs are validated, including a 365-day minimum for the production environment.

| Test | Expected behavior | Observed outcome |
| --- | --- | --- |
| GCS-01 — Development, 30 days | Plan and deploy | Passed; four resources created and checked |
| GCS-02 — Production, 365 days | Valid plan | Passed; plan only, never applied |
| GCS-03 — Production, 30 days | Reject below-minimum retention | Passed; Terraform rejected the plan |

The development bucket was destroyed, active lookup returned HTTP 404, and Terraform state was empty. Google Cloud retained a soft-deleted bucket under its default seven-day policy and scheduled the KMS key version for destruction. These are recorded as residual lifecycle states, not ignored.

[Module documentation and test procedures](terraform/modules/compliant-gcs-bucket/README.md) · [Attestation](evidence/lab-2-4/attestation.json) · [Independent verification](evidence/lab-2-4/verification.txt) · [Production plan](evidence/lab-2-4/production-plan.txt) · [Cleanup evidence](evidence/lab-2-4/cleanup.txt) · [Implementation/evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/f90d498000696a8da4afadb3f4aac9f97a0b6ab9)

## Lab 2.5 — Infrastructure as code as compliance evidence

The evidence vault uses an S3 Object Lock configuration with versioning, AES256 encryption, public access restrictions, one-day GOVERNANCE retention, and a bucket-deletion policy. The capture script collects a fresh Terraform plan, live state, Git commit details and Terraform version, hashes each artifact using SHA-256, and uploads a compressed bundle with a checksum. A receipt records the precise S3 VersionId.

| Test | Observed outcome |
| --- | --- |
| Deployment | 11 source resources recreated; seven vault resources deployed |
| Bucket retention | AWS independently confirmed GOVERNANCE, one day |
| Upload | One 4,405-byte bundle; nonempty VersionId and full-object SHA-256 checksum returned |
| Version-specific retention | Confirmed on the uploaded version; retain until December 28, 2026, 17:50:02 UTC |
| Negative deletion test | AccessDenied explicitly attributed to Object Lock; CLI exit code 254 |
| Independent integrity test | Exact version retrieved; all four artifact hashes and sizes matched manifest |
| Authorized cleanup | Governance bypass removed the test version; both states empty; lab-bucket query returned [] |

The script improves on the course's sample by failing on capture errors or empty files, validating JSON, using Python's SHA-256 implementation, requesting an upload checksum, protecting temporary files, and checking that a VersionId is returned. Cosign signing was deferred to Lab 4.4. The bundle was deliberately deleted after successful testing; the receipt and recorded verification remain, but the historical S3 evidence URI is no longer retrievable.

[Vault and capture documentation](terraform/primitives/evidence-vault/README.md) · [Capture script](scripts/capture-evidence.sh) · [Receipt](evidence/lab-2-5/receipt.json) · [Retention](evidence/lab-2-5/retention.json) · [Deletion test](evidence/lab-2-5/deletion-test.txt) · [Object metadata](evidence/lab-2-5/object-metadata.json) · [Integrity verification](evidence/lab-2-5/integrity-verification.txt) · [Implementation/evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/6b22dacd02b6c2b655af0087f13ad30c4dd7f93c)

## Lab 3.3 — Writing compliance policies in Rego

This lab implements the next layer of compliance engineering: an automated assessment of proposed infrastructure before deployment. Open Policy Agent (OPA) evaluates three NIST-mapped Rego policies against synthetic unit-test inputs and two actual Terraform JSON plans. No cloud resources were applied.

| Policy | Severity | Unit tests | Original violations | Remediated violations |
| --- | --- | ---: | ---: | ---: |
| SC-28 — Customer-managed encryption key | High | 2/2 | 1 | 0 |
| AC-3 — Bucket access restrictions and management port exposure | Critical | 3/3 | 2 | 0 |
| CM-6 — Required compliance labels | Medium | 3/3 | 1 | 0 |
| **Total** | | **8/8** | **4** | **0** |

The original fixture contains one baseline bucket, three intentionally deficient buckets and a public SSH rule alongside planned key and network resources. The remediated fixture retains the same resource addresses and corrects each of the four findings. Both plans, both assessment results and the unit-test evidence are retained, enabling a reproducible before-and-after comparison.

OPA returned empty deny sets for the corrected input under the tested rule logic. This does not establish complete NIST compliance, validate physical deployment, or establish a GitHub CI merge gate. Lab 3.4 adds a local enforcement gate; Lab 4.3 integrates it into GitHub CI. See the policy README for coverage gaps, including unresolved CMEK values, nested module traversal, firewall range handling and label-value validation.

[Policy documentation](policies/README.md) · [Unit-test results](evidence/lab-3-3/opa-test-results.json) · [Original plan](evidence/lab-3-3/noncompliant-plan.json) · [Original findings](evidence/lab-3-3/noncompliant-results.json) · [Remediated plan](evidence/lab-3-3/remediated-plan.json) · [Remediated findings](evidence/lab-3-3/remediated-results.json) · [Implementation/evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/9b26b9746dc5e4c5a961bfd844e1f95040e512eb)

## Lab 3.4 — Integrating policy-as-code with Terraform

The policy library now contains three additional AWS-specific Rego policies. Conftest evaluates a saved Terraform plan before an apply could be permitted. The `policy-gate.sh` wrapper regenerates plan JSON, validates its root-level S3 coverage, runs all three AWS namespaces, preserves their machine-readable decisions, and returns a failing exit status when evaluation fails.

| Test | Healthy S3 plan | Intentionally broken S3 plan |
| --- | --- | --- |
| Planned resource creations | 11 | 10 |
| Root-level S3 buckets in scope | 2 | 2 |
| SC-28 — Matching encryption configuration | PASS | FAIL: primary bucket missing encryption resource |
| AC-3 — All four public access block flags | PASS | PASS |
| CM-6 — Required tag keys | PASS | PASS |
| Gate outcome | Accepted (exit 0) | Rejected (exit 1) |

The negative fixture was prepared in a separate temporary directory, removing the primary encryption configuration and the output that depended on it. The original compliant S3 configuration was not modified. Both plans were generated successfully without deployment. The existing eight GCP policy unit tests also passed. The GCP-only checks reported no failures against the AWS plan, illustrating why a passing evaluation without resource coverage is not sufficient evidence.

The saved result files were verified locally and reviewed from GitHub, including the exact SC-28 finding and the absence of additional findings in the broken case. This demonstrates a **local fail-closed gate for the tested S3 plans**, not an actual blocked GitHub merge in Lab 3.4. Lab 4.3 subsequently integrates the script into CI and demonstrates an enforced block. The rule set does not establish full NIST compliance or runtime control effectiveness.

[Detailed policy gate documentation](policies/README.md#lab-34--integrating-policy-as-code-with-terraform) · [Gate script](scripts/policy-gate.sh) · [Compliant plan](evidence/lab-3-4/compliant-plan.json) · [Broken plan](evidence/lab-3-4/broken-plan.json) · [Passing results](evidence/lab-3-4/conftest-pass.json) · [Rejected results](evidence/lab-3-4/conftest-fail.json) · [Verification](evidence/lab-3-4/gate-verification.txt) · [Implementation/evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/673c64b41346561b6954481f96b2135614d3a155)

## Lab 4.3 — Building a GRC evidence pipeline

This lab moves plan-time compliance from a local shell into GitHub Actions. Three IAM resources establish repository-scoped OIDC federation; the workflow obtains temporary AWS credentials, initializes and validates the S3 Terraform configuration, generates a saved plan, runs the Lab 3.4 Conftest wrapper, scans Terraform with tfsec, uploads named evidence, and comments on the pull request. The `main` branch requires the `grc-gate` status check, including for the repository administrator.

| Measurement | [Passing PR #1](https://github.com/CybersecurityMom/cgep-labs/pull/1) | [Rejected PR #2](https://github.com/CybersecurityMom/cgep-labs/pull/2) |
| --- | --- | --- |
| AWS OIDC and Terraform plan | Success; 11 proposed creations | Success; 11 proposed creations |
| SC-28 / CM-6 | PASS / PASS | PASS / PASS |
| AC-3 | PASS | FAIL — primary bucket public access block incomplete |
| tfsec severity gate | PASS; versioning warning remains in full SARIF | FAIL — HIGH: public ACL block disabled |
| Result | [Successful run](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52171568186); PR merged | [Failed run](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52172029752); merge state BLOCKED, PR closed without merging |
| Evidence artifact | Uploaded, 4,445 bytes | Uploaded despite failure, 4,690 bytes |

The negative branch changed only `block_public_acls` for the primary bucket from true to false. The saved Conftest response names AC-3 and the affected bucket; the independent tfsec result flags the same configuration defect. Both plans retained two root-level S3 buckets, and neither plan was applied. GitHub's merge-state snapshot independently records `BLOCKED`. This demonstrates a preventive change-control mechanism for the tested condition, not an assessment of all possible cloud risks.

The scanning exception is deliberately scoped to the course's SSE-S3 design (customer-managed-key check excluded until the KMS lab). A green severity gate does not mean a finding-free scan. OIDC uses the course's broad AWS managed read-only policy, narrowed repository subject conditions, and an explicit external-PR guard; this is not a production least-privilege design or a complete trust-boundary test.

[Pipeline implementation and test documentation](terraform/primitives/oidc-trust/README.md) · [Workflow](.github/workflows/grc-gate.yml) · [Passing evidence](evidence/lab-4-3/passing/) · [Rejected evidence](evidence/lab-4-3/rejected/) · [Blocked merge](evidence/lab-4-3/merge-blocked.json) · [Evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/03316f1f77dcebd1cc18ab3f3fab2b9aced8b221)

## Lab 4.4 — Evidence management and chain of custody

The Lab 4.3 pipeline was extended with Cosign 3.1.7 and AWS S3 Object Lock. GitHub OIDC establishes the signing identity without a long-lived signing key. A new signing script packages the current run's five evidence files and signed execution metadata, computes a SHA-256 digest, signs the archive, and writes four objects under a run-and-attempt-specific S3 prefix. Each upload requests a checksum and conditional creation; the receipt records exact object versions. The verifier downloads those versions, checks the digest, validates the signature against the expected GitHub workflow and issuer, compares the signed metadata with the receipt, and checks active GOVERNANCE retention on each version.

| Test | Observed result |
| --- | --- |
| Vault provisioning | Seven resources created; one-day GOVERNANCE retention |
| IAM upload scope | Inline policy grants `s3:PutObject` only under the vault's `runs/` prefix |
| Positive CI run | [Run 52174543876](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52174543876), attempt 1, [PR #4](https://github.com/CybersecurityMom/cgep-labs/pull/4): signing, storage, artifact upload and final gate succeeded |
| Independent verification | SHA-256, Cosign identity and signature, signed metadata, and active retention on four exact versions passed; `CHAIN INTACT` |
| Negative integrity test | Locally altered bundle rejected with `FAIL: SHA-256 mismatch`; original cloud object was not modified |

This is evidence of tested authenticity, integrity, timeliness through Sigstore verification, and preservation during the observed retention period. Governance retention is bypassable by authorized principals; it is not permanent immutable storage. The new workflow is designed to sign complete evidence on policy-failing runs, but this behavior has not yet been independently exercised in Lab 4.4. The vault remains active for subsequent labs.

[Detailed chain-of-custody writeup](WRITEUP.md) · [Signing script](scripts/sign-evidence.sh) · [Verification script](scripts/verify-evidence.sh) · [Receipt and verification records](evidence/lab-4-4/)

## Lab 5.2 — AWS security services baseline (partial)

The full baseline defines a multi-region CloudTrail management-event trail with log-file validation, a dedicated S3 bucket with encryption and public-access prevention, and the Security Hub CSPM NIST SP 800-53 Rev 5 and AWS Foundational Security Best Practices subscriptions. Initial AWS preflight succeeded for CloudTrail but Security Hub's DescribeHub operation returned an explicit deny in an AWS Organizations service control policy (SCP). The account remained on its free plan, with no permission or subscription workaround attempted.

| Check | Observed outcome |
| --- | --- |
| Full baseline | Terraform validation passed; plan proposed nine additions, no changes or removals |
| Scoped CloudTrail deployment | Six resources created; Security Hub resources excluded |
| Live configuration and logging | Multi-region and global service events enabled; log-file validation enabled; logging active; management events only |
| Log bucket | AES256 default encryption and all four public access block flags independently verified |
| Security Hub | Blocked at preflight by explicit SCP deny; no enablement attempted; no actual findings captured |
| AWS Config | Optional service omitted |
| Cleanup | Six managed resources destroyed; empty Terraform state and zero matching AWS trails and log buckets confirmed |

The full lab remains partially complete pending authorized access to Security Hub or an instructor-approved alternative. Log-file validation was confirmed as a configuration setting, not by verifying a delivered digest. The signed pull-request gate evaluates the existing Lab 2.3 fixture; it is not a validation of this baseline's live configuration or a signature over these specific findings files.

[Baseline documentation](terraform/baselines/aws/README.md) · [Evidence](evidence/lab-5-2/) · [Account restriction](evidence/lab-5-2/securityhub-restriction.json) · [Cleanup](evidence/lab-5-2/cleanup.txt)

## Lab 5.4 — GCP security services baseline (partial)

The GCP baseline connects GitHub Actions to a dedicated service account using scoped Workload Identity Federation and enables project-level Data Access audit configuration for Cloud Storage, Cloud KMS and IAM. An existing organization was identified, but the authenticated principal did not have the three tested Organization Policy administration permissions. No permission escalation or billing-plan upgrade was attempted.

| Check | Observed outcome |
| --- | --- |
| Terraform deployment | Eight managed resources created |
| Audit configuration | Three services, each with ADMIN_READ, DATA_READ and DATA_WRITE independently verified |
| GitHub OIDC | Initial STS rejection traced to immutable subject format; a single provider update corrected the condition without loosening the repository/owner/workflow restrictions |
| Keyless API access | [Successful run](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52179630342), attempt 2: read-only GCS listing returned zero buckets; evidence artifact uploaded |
| Service account keys | Zero user-managed keys |
| Organization Policy | Blocked: no create, update or delete permissions returned; optional controls not deployed or tested |
| Cleanup | Eight destroyed; empty state, no lab service account, no active lab pool, soft-deleted pool state and original audit configuration independently verified; three lab variables removed |

The audit configuration evidence does not establish delivery of individual log records. The Viewer role is broader than least privilege for the listing operation. The cleanup evidence records the pool's `DELETED` lifecycle state rather than assuming immediate permanent deletion.

[Baseline documentation](terraform/baselines/gcp/README.md) · [Evidence](evidence/lab-5-4/) · [Federation proof](evidence/lab-5-4/wif-demo.json) · [Permission exception](evidence/lab-5-4/org-policy-permissions.json) · [Cleanup](evidence/lab-5-4/cleanup.txt)

## Lab 6.1 — OSCAL: machine-readable control documentation

Using Compliance Trestle 5.2.2, the S3 Terraform primitive is described in an OSCAL component definition with four NIST SP 800-53 Rev. 5 control implementation narratives: SC-28, AC-3, AU-3 and CM-6. A profile selects these controls from a pinned NIST catalog. Each narrative links to exact versioned S3 evidence and its receipt from the successful GRC Actions run 52180581837.

| Check | Observed outcome |
| --- | --- |
| Component definition and profile | Both passed Trestle validation |
| Profile resolution | Resolved catalog generated |
| Version-specific evidence | Actual key and VersionId included in the evidence link; receipt identifies signature, hash and bundle versions |
| Independent chain verification | SHA-256, Cosign workflow identity, signed metadata and active governance retention verified; CHAIN INTACT |
| Scope | Partial control implementation narratives, not full control effectiveness or organizational certification |

No additional infrastructure was deployed; the existing evidence vault was read. The verified result is time-bound and may not reproduce after evidence retention expires or the vault is removed. [OSCAL documentation](oscal/README.md) · [Component definition](oscal/components/compliant-s3.json) · [Profile](oscal/profiles/cge-p-minimum.json) · [Evidence](evidence/lab-6-1/).

## Control coverage at a glance

These are lab-specific mappings to NIST SP 800-53 control objectives, not a complete control assessment.

| Control | Objective | AWS 2.3 | GCP 2.4 |
| --- | --- | --- | --- |
| SC-12 | Cryptographic key establishment and management | Not explicitly assessed | CMEK and scoped key access |
| SC-13 | Cryptographic protection | Not separately mapped in this lab | CMEK and rotation configuration |
| SC-28 | Protection of information at rest | AES256 bucket encryption | Default CMEK configured |
| AC-3 | Access enforcement | Public access restrictions | Uniform access and public access prevention |
| AU-3 | Content of audit records | Server access logging configured | Not assessed |
| AU-6 | Audit record review, analysis and reporting | Separate log destination supports review; review not tested | Not assessed |
| AU-11 | Audit record retention | Not assessed | Retention baseline on storage; actual audit records not tested |
| CM-6 | Configuration settings | Tags and primary versioning | Required labels and security configuration baseline |

Lab 2.5 extends the earlier mappings through protection of audit information (AU-9), retention (AU-11), and evidence integrity (SI-7), alongside the vault's SC-28 and AC-3 configuration settings. See the [Lab 2.5 control mapping](terraform/primitives/evidence-vault/README.md#control-mapping) for precise evidence and limitations.

Labs 3.3 and 3.4 operationalize selected SC-28, AC-3 and CM-6 requirements as executable plan-time checks for Google Cloud and AWS, respectively. Lab 4.3 extends these checks to pull requests and adds mappings to CM-3 (change control), CA-2/CA-7 (assessment and monitoring), RA-5 (static scanning), and AU-9 (evidence protection objectives). Lab 4.4 adds version-specific evidence preservation and cryptographic verification in support of AU-9 (protection of audit information), AU-11 (retention), SI-7 (integrity), and SC-13 (cryptographic protection); see the [chain-of-custody writeup](WRITEUP.md). See the [policy library](policies/README.md#policy-catalog) for tested requirements and boundaries.

## Evidence methodology

1. **Define:** express the intended configuration in Terraform and map it to a control objective.
2. **Validate:** check Terraform configuration and input constraints.
3. **Plan:** review proposed changes; retain a machine-readable plan where applicable.
4. **Apply:** deploy only the intended lab environment.
5. **Verify:** query the cloud service independently of Terraform.
6. **Document:** record expected versus observed behavior, failures, assumptions, and limitations.
7. **Clean up:** destroy lab infrastructure and check remaining cloud lifecycle state.
8. **Version:** commit source and evidence to GitHub.

Lab 2.5 adds cryptographic manifest generation, exact-version storage receipts, negative deletion testing, and independent byte-level verification to this workflow. Hash agreement establishes consistency with the stored manifest; it is not by itself a signature or proof of authorship.

Lab 3.3 adds a plan-only assessment and remediation feedback loop: generate a proposed plan, run policy unit tests, evaluate the plan, correct the source, regenerate, and retain both sets of results. It intentionally stops before applying either plan. Lab 3.4 adds an explicit pass/fail enforcement decision, validates basic resource coverage, and archives both accepted and rejected AWS plans with Conftest output. Neither AWS plan was applied. Lab 4.3 runs these checks within GitHub Actions, archives positive and negative run results, and requires a successful status check for merging into the protected branch. Lab 4.4 extends this trail with signed current-run metadata, version-specific receipts, independent verification, and a local negative integrity test.

A plan describes intention, not a completed deployment. Terraform state and outputs describe Terraform's recorded view. Cloud API verification provides separate configuration observations. None, in isolation, proves ongoing control effectiveness or organizational compliance.

## Environment and prerequisites

The labs were executed on an Apple Silicon Mac using zsh, Homebrew, Git, GitHub CLI, Terraform 1.17.3, AWS CLI v2, and Google Cloud CLI. Provider versions used: AWS 5.100.0, random 3.9.1, Google 5.45.2. Lab 3.3 also used OPA 1.23.3 with Rego v1 on darwin/arm64. Lab 3.4 used Conftest 0.71.1 (embedded OPA 1.21.1), the standalone OPA test suite, Bash and Python 3. Lab 4.3 used a GitHub-hosted Ubuntu runner, Terraform 1.17.3, Conftest 0.71.1, tfsec 1.28.14 and commit-pinned actions. Lab 4.4 added Cosign 3.1.7 on the runner and the Apple Silicon Mac. Lab-specific README files contain the details necessary for reviewing the configurations.

Reproduction requires authorized lab accounts, appropriate permissions, a verified project/region, and usable temporary credentials. The AWS lab used us-east-2 because of the account's regional restriction rather than the course's default region. The GCP lab used us-central1.

## Security, cost, and data handling

- The repository was initially private and was made public during Lab 4.3. A preliminary screen of the then-current tracked files and newly downloaded Lab 4.3 evidence found no common credential patterns; infrastructure identifiers remain visible and full Git-history secret screening and sanitization have not been completed. Do not treat this as a comprehensive security audit. Review future plans, artifacts and logs for sensitive content before publishing.
- Do not commit access tokens, secret keys, ADC credential files, live Terraform state, binary plans, or private variable files. The course-specific [.gitignore](.gitignore) excludes Terraform working files.
- JSON evidence is deliberately tracked; it is not automatically safe just because it has a different filename from live Terraform state.
- Cloud budgets and free-trial credits were part of the lab cost-management approach. A budget alert is not a spending cap. Final billing was not independently verified.
- Lab 4.4's evidence vault and OIDC role remain deployed for the remaining course. Each successful signing attempt stores four new versioned objects. Retention expiration does not automatically delete objects; storage and requests may incur charges. Coordinate any cleanup with the required CI gate before deleting the bucket or removing upload permission.
- No production or customer data was used in these exercises. Deployment status, residual cloud resources, and evidence limitations are recorded in each lab.

## Scope and attribution

These are guided educational implementations from the GRC Engineering Club's CGE-P lab guides, executed with hands-on troubleshooting and documentation. They demonstrate practical lab experience, not an independently designed production platform, a completed certification, a formal audit, or a guarantee of compliance.

- [GRC Engineering Club lab repository](https://github.com/GRCEngClub/cgep-labs)
- [Lab 2.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_03_first_compliant_resource.md)
- [Lab 2.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_04_terraform_modules_for_compliance.md)

- [Lab 2.5 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_05_iac_as_compliance_evidence.md)

- [Lab 3.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_03_writing_compliance_policies_rego.md)

- [Lab 3.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_04_integrating_pac_with_terraform.md)

- [Lab 4.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_03_grc_evidence_pipeline.md)

- [Lab 4.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_04_evidence_chain_of_custody.md)

- [Lab 5.2 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/05_02_aws_security_services.md)

- [Lab 5.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/05_04_gcp_security_services.md)

- [Lab 6.1 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/06_01_introduction_to_oscal.md)

The next milestone is Chapter 7, the capstone. The Lab 5.2 Security Hub and Lab 5.4 Organization Policy requirements remain deferred pending authorized access or an instructor-approved alternative.
