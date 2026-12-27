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
| 4.3 | Building a GRC evidence pipeline | Next | GitHub Actions and AWS OIDC |
| Later labs and capstone | Policy-as-code, automated evidence pipelines, cloud baselines, OSCAL | Planned | Not yet implemented |

## What has been demonstrated

- **Multi-cloud Infrastructure as Code (IaC):** deployed a standalone AWS S3 configuration and a reusable Google Cloud Terraform module in real lab accounts.
- **Security by configuration:** encoded encryption, public access restrictions, key management, retention, versioning, logging configuration, and consistent resource metadata.
- **Preventive control testing:** demonstrated that a production storage configuration with an insufficient retention period is rejected before deployment, and that a protected evidence object cannot be deleted without the authorized governance bypass.
- **Independent verification:** queried AWS and Google Cloud APIs through their CLIs to compare actual resource settings with Terraform configuration and outputs.
- **Evidence collection:** preserved Terraform plan/state exports, a structured module attestation, a production plan, independent GCP verification and cleanup records, and a version-specific AWS evidence receipt, retention response, negative-test transcript, and hash verification.
- **Evidence integrity and chain of custody:** automated capture of four workspace artifacts, created a SHA-256 manifest, uploaded a versioned bundle into an Object Lock vault, and independently downloaded and verified the exact version before teardown.
- **Policy-as-code and remediation testing:** evaluated real Terraform JSON plans against three NIST-mapped Rego policies, recorded eight passing unit tests, detected four intentional violations, and verified zero findings after correcting the same resource addresses in a separate fixture.
- **Fail-closed plan-time enforcement:** extended the policy library with three AWS rules and a Bash/Conftest gate. Demonstrated that the valid S3 plan exits successfully while an otherwise comparable plan lacking its primary encryption configuration is rejected with exit code 1. Validated the saved gate decisions and preserved the input plans.
- **Operational accountability:** investigated authentication failures, accommodated account region restrictions, reviewed cloud resource lifecycle behavior, and verified teardown rather than relying solely on Terraform's success message.

Across Labs 2.3–2.5, Terraform reported **33 resource creation and destruction events of each type** (11 in Lab 2.3, four in Lab 2.4, and 18 in Lab 2.5, including 11 recreated Lab 2.3 resources and seven evidence-vault resources). These counts include configuration objects and random identifiers, not distinct cloud services. GCP deletion has asynchronous lifecycle states described below. Both AWS workspaces were verified empty at the end of Lab 2.5. Labs 3.3 and 3.4 generated two eight-resource GCP plans and two AWS plans (11 and 10 proposed creations), respectively, without applying them. They add no deployed resources to these counts.

## Repository structure

```text
cgep-labs/
├── README.md
├── .gitignore
├── terraform/
│   ├── primitives/
│   │   ├── compliant-s3/             # Lab 2.3: AWS data + logging buckets
│   │   ├── compliant-gcs/            # Lab 2.4: development consumer
│   │   ├── compliant-gcs-prod/       # Lab 2.4: production plan only
│   │   ├── compliant-gcs-negative/   # Lab 2.4: rejected production configuration
│   │   ├── evidence-vault/           # Lab 2.5: protected evidence storage
│   │   ├── policy-fixture/           # Lab 3.3: intentionally flawed plan-only fixture
│   │   └── policy-fixture-remediated/ # Lab 3.3: corrected plan-only fixture
│   └── modules/
│       └── compliant-gcs-bucket/    # Shared GCS/KMS compliance module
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
│   └── policy-gate.sh               # Lab 3.4: Conftest plan-time gate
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
    └── lab-3-4/
        ├── compliant-plan.json
        ├── broken-plan.json
        ├── conftest-pass.json
        ├── conftest-fail.json
        ├── conftest-version.txt
        ├── gate-verification.txt
        ├── gcp-on-aws.txt
        └── opa-test-results.json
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

OPA returned empty deny sets for the corrected input under the tested rule logic. This does not establish complete NIST compliance, validate physical deployment, or establish a GitHub CI merge gate. Lab 3.4 adds a local enforcement gate; CI integration is the next milestone. See the policy README for coverage gaps, including unresolved CMEK values, nested module traversal, firewall range handling and label-value validation.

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

The saved result files were verified locally and reviewed from GitHub, including the exact SC-28 finding and the absence of additional findings in the broken case. This demonstrates a **local fail-closed gate for the tested S3 plans**, not an actual blocked GitHub merge or an installed CI workflow. The rule set does not establish full NIST compliance or runtime control effectiveness.

[Detailed policy gate documentation](policies/README.md#lab-34--integrating-policy-as-code-with-terraform) · [Gate script](scripts/policy-gate.sh) · [Compliant plan](evidence/lab-3-4/compliant-plan.json) · [Broken plan](evidence/lab-3-4/broken-plan.json) · [Passing results](evidence/lab-3-4/conftest-pass.json) · [Rejected results](evidence/lab-3-4/conftest-fail.json) · [Verification](evidence/lab-3-4/gate-verification.txt) · [Implementation/evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/673c64b41346561b6954481f96b2135614d3a155)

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

Labs 3.3 and 3.4 operationalize selected SC-28, AC-3 and CM-6 requirements as executable plan-time checks for Google Cloud and AWS, respectively. See the [policy library](policies/README.md#policy-catalog) for tested requirements and boundaries.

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

Lab 3.3 adds a plan-only assessment and remediation feedback loop: generate a proposed plan, run policy unit tests, evaluate the plan, correct the source, regenerate, and retain both sets of results. It intentionally stops before applying either plan. Lab 3.4 adds an explicit pass/fail enforcement decision, validates basic resource coverage, and archives both accepted and rejected AWS plans with Conftest output. Neither AWS plan was applied.

A plan describes intention, not a completed deployment. Terraform state and outputs describe Terraform's recorded view. Cloud API verification provides separate configuration observations. None, in isolation, proves ongoing control effectiveness or organizational compliance.

## Environment and prerequisites

The labs were executed on an Apple Silicon Mac using zsh, Homebrew, Git, GitHub CLI, Terraform 1.17.3, AWS CLI v2, and Google Cloud CLI. Provider versions used: AWS 5.100.0, random 3.9.1, Google 5.45.2. Lab 3.3 also used OPA 1.23.3 with Rego v1 on darwin/arm64. Lab 3.4 used Conftest 0.71.1 (embedded OPA 1.21.1), the standalone OPA test suite, Bash and Python 3. Lab-specific README files contain the details necessary for reviewing the configurations.

Reproduction requires authorized lab accounts, appropriate permissions, a verified project/region, and usable temporary credentials. The AWS lab used us-east-2 because of the account's regional restriction rather than the course's default region. The GCP lab used us-central1.

## Security, cost, and data handling

- The repository is private. Evidence contains cloud infrastructure identifiers and should be reviewed and sanitized before any public sharing.
- Do not commit access tokens, secret keys, ADC credential files, live Terraform state, binary plans, or private variable files. The course-specific [.gitignore](.gitignore) excludes Terraform working files.
- JSON evidence is deliberately tracked; it is not automatically safe just because it has a different filename from live Terraform state.
- Cloud budgets and free-trial credits were part of the lab cost-management approach. A budget alert is not a spending cap. Final billing was not independently verified.
- No production or customer data was used in these exercises. Deployment status, residual cloud resources, and evidence limitations are recorded in each lab.

## Scope and attribution

These are guided educational implementations from the GRC Engineering Club's CGE-P lab guides, executed with hands-on troubleshooting and documentation. They demonstrate practical lab experience, not an independently designed production platform, a completed certification, a formal audit, or a guarantee of compliance.

- [GRC Engineering Club lab repository](https://github.com/GRCEngClub/cgep-labs)
- [Lab 2.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_03_first_compliant_resource.md)
- [Lab 2.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_04_terraform_modules_for_compliance.md)

- [Lab 2.5 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_05_iac_as_compliance_evidence.md)

- [Lab 3.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_03_writing_compliance_policies_rego.md)

- [Lab 3.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_04_integrating_pac_with_terraform.md)

The next milestone is [Lab 4.3 — Building a GRC Evidence Pipeline](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_03_grc_evidence_pipeline.md).
