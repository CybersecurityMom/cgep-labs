# CGE-P Labs | Compliance-as-Code Portfolio

**Aqueelah Emanuel · CybersecurityMom**

Hands-on GRC engineering coursework through the [GRC Engineering Club](https://github.com/GRCEngClub/cgep-labs). This repository documents my practical work toward the CGE-P practitioner certification, using infrastructure-as-code, cloud-native security controls, reproducible tests, and machine-readable compliance evidence.

My background in cybersecurity, federal information security, NIST control documentation, software testing, and technical writing informs this work. The goal is to connect traditional governance, risk, and compliance activities with engineering practices that implement, verify, and document controls directly in cloud environments.

## Progress

Status as of December 26, 2026 (US Eastern time). These are self-reported lab milestones, not an instructor's grading determination or a claim that certification has been earned.

| Lab | Focus | Status | Artifacts |
| --- | --- | --- | --- |
| Setup | Local development environment, Git, GitHub, cloud CLI tools | Complete | [Repository structure](#repository-structure) |
| 2.3 | First compliant resource — AWS S3 | Executed, verified, cleaned up | [Lab documentation](terraform/primitives/compliant-s3/README.md) · [Evidence](evidence/lab-2-3/) |
| 2.4 | Reusable compliance module — Google Cloud Storage and KMS | Development deployed and cleaned up; production plan and negative test completed | [Lab documentation](terraform/modules/compliant-gcs-bucket/README.md) · [Evidence](evidence/lab-2-4/) |
| 2.5 | Infrastructure-as-code as compliance evidence | Next | Not started |
| Later labs and capstone | Policy-as-code, automated evidence pipelines, cloud baselines, OSCAL | Planned | Not yet implemented |

## What has been demonstrated

- **Multi-cloud Infrastructure as Code (IaC):** deployed a standalone AWS S3 configuration and a reusable Google Cloud Terraform module in real lab accounts.
- **Security by configuration:** encoded encryption, public access restrictions, key management, retention, versioning, logging configuration, and consistent resource metadata.
- **Preventive control testing:** demonstrated that a production storage configuration with an insufficient retention period is rejected before deployment.
- **Independent verification:** queried AWS and Google Cloud APIs through their CLIs to compare actual resource settings with Terraform configuration and outputs.
- **Evidence collection:** preserved Terraform plan/state exports, a structured module attestation, a production plan, and independent GCP verification and cleanup records.
- **Operational accountability:** investigated authentication failures, accommodated account region restrictions, reviewed cloud resource lifecycle behavior, and verified teardown rather than relying solely on Terraform's success message.

Across the first two labs, Terraform reported **15 managed resources created and subsequently destroyed** (11 in Lab 2.3 and four in Lab 2.4). This count includes Terraform-managed configuration resources and a random identifier; it is not a count of 15 distinct cloud services. GCP deletion has asynchronous lifecycle states described below.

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
│   │   └── compliant-gcs-negative/   # Lab 2.4: rejected production configuration
│   └── modules/
│       └── compliant-gcs-bucket/    # Shared GCS/KMS compliance module
└── evidence/
    ├── lab-2-3/
    │   ├── plan.json
    │   └── state.json
    └── lab-2-4/
        ├── plan.json
        ├── attestation.json
        ├── verification.txt
        ├── production-plan.txt
        └── cleanup.txt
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

## Evidence methodology

1. **Define:** express the intended configuration in Terraform and map it to a control objective.
2. **Validate:** check Terraform configuration and input constraints.
3. **Plan:** review proposed changes; retain a machine-readable plan where applicable.
4. **Apply:** deploy only the intended lab environment.
5. **Verify:** query the cloud service independently of Terraform.
6. **Document:** record expected versus observed behavior, failures, assumptions, and limitations.
7. **Clean up:** destroy lab infrastructure and check remaining cloud lifecycle state.
8. **Version:** commit source and evidence to GitHub.

A plan describes intention, not a completed deployment. Terraform state and outputs describe Terraform's recorded view. Cloud API verification provides separate configuration observations. None, in isolation, proves ongoing control effectiveness or organizational compliance.

## Environment and prerequisites

The labs were executed on an Apple Silicon Mac using zsh, Homebrew, Git, GitHub CLI, Terraform 1.17.3, AWS CLI v2, and Google Cloud CLI. Provider versions used: AWS 5.100.0, random 3.9.1, Google 5.45.2. Lab-specific README files contain the details necessary for reviewing the configurations.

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

The next milestone is Lab 2.5: preserving compliance evidence with controlled object storage and evidence integrity mechanisms.
