# Lab 2.4 — Terraform Modules for Compliance

**Platform:** Google Cloud · **Approach:** Reusable Infrastructure as Code · **Status:** Development deployed, independently verified and cleaned up; production plan and negative test completed.

## Objective

Create a reusable Google Cloud Storage (GCS) module that integrates security requirements into a common infrastructure component. Instead of asking every consumer to remember encryption, access restrictions, rotation, labels, and retention rules, this module defines the baseline in code.

The key engineering distinction from Lab 2.3 is reuse: development and production consumers use the same module, while input validation rejects a deliberately nonconforming production retention value. This is a preventive configuration check, not merely a report of a violation after the resource has been created.

## Environment

| Component | Value |
| --- | --- |
| Terraform | 1.17.3 |
| Google provider | 5.45.2 (constraint: ~> 5.0) |
| Google Cloud CLI | 596.0.2 |
| Region / key ring location | us-central1 |
| Authentication | Application Default Credentials (ADC) |
| Development retention | 30 days |
| Production minimum retention | 365 days |
| Key rotation interval | 7,776,000 seconds (90 days) |

The course configuration declares Terraform >= 1.6. The cross-variable production retention validation requires Terraform 1.9 or later, as identified during the lab; the actual tested version was 1.17.3. The declared minimum in source has not been changed in this documentation update.

## Architecture

```mermaid
flowchart TD
    A[Development consumer: 30 days] --> M[Shared compliance module]
    B[Production consumer: 365 days] --> M
    C[Negative test: prod / 30 days] --> V[Input validation]
    V -->|Rejected at plan time| X[No deployment]
    M --> K[Cloud KMS key ring and crypto key]
    M --> I[Key-level IAM binding for GCS service agent]
    K -->|Default CMEK| G[Cloud Storage bucket]
    I -->|Encryption and decryption access| G
    M --> G
    M --> T[Compliance attestation output]
    CLI[Google Cloud CLI] -->|Independent configuration checks| G
    CLI -->|Key configuration checks| K
```

The module discovers the project's Cloud Storage service account, creates a KMS key ring and customer-managed crypto key, grants that service account the encryption/decryption role at the key scope, then configures the bucket to use the key. The bucket depends on the key IAM member. Shared module logic establishes the required labels and security settings.

### Managed resources

| Resource | Purpose |
| --- | --- |
| `google_kms_key_ring.ring` | Regional container for cryptographic keys |
| `google_kms_crypto_key.key` | CMEK with a 90-day rotation configuration |
| `google_kms_crypto_key_iam_member.gcs_encrypter` | Key-scoped permission for the GCS service account |
| `google_storage_bucket.bucket` | Storage bucket implementing the module's security and retention settings |

A `google_storage_project_service_account` data source retrieves the service account identity; it is not counted as a created resource. Four managed resources were added in the development deployment.

## Control mapping

| NIST SP 800-53 control | Module implementation | Evidence and boundary |
| --- | --- | --- |
| SC-12 — Cryptographic key establishment and management | Customer-managed key and key-scoped GCS service account permission | Terraform plan; independently observed key configuration. Full key management processes were not assessed |
| SC-13 — Cryptographic protection | Cloud KMS ENCRYPT_DECRYPT key with 90-day rotation configuration | Google CLI confirmed purpose and rotation interval; actual rotation event not observed |
| SC-28 — Protection of information at rest | Default CMEK reference on bucket | Google CLI confirmed default key reference; no object uploaded to test data encryption |
| AC-3 — Access enforcement | Uniform bucket-level access and enforced public access prevention | Both independently returned expected values; all possible IAM permissions not assessed |
| AU-11 — Audit record retention | Retention policy with validated input; production minimum 365 days | Development retention independently verified; production plan and negative validation tested. No actual audit record retention or retention lock tested |
| CM-6 — Configuration settings | Required labels override additional caller labels; baseline security settings fixed in module | All four required development label values and versioning independently verified |

These are scope-limited mappings to control objectives, not a claim of complete NIST compliance or ongoing operational effectiveness.

## Configuration contract

| Input | Type | Default / requirement |
| --- | --- | --- |
| `gcp_project` | string | Required authorized project ID |
| `location` | string | us-central1 |
| `kms_location` | string | us-central1; must be compatible with bucket location |
| `project_label` | string | Required; lowercase name pattern, 3–21 characters, starts with a letter |
| `environment` | string | Required; dev, staging, or prod |
| `retention_days` | number | Required; 1–3650; prod must be at least 365 |
| `bucket_name_suffix` | string | Required; 3–30 lowercase alphanumerics or hyphens; use unique value |
| `labels` | map(string) | Optional empty map; required labels take precedence |

The module does not expose switches to turn off CMEK, versioning, uniform access, or public access prevention. Required labels are applied over optional caller labels via `merge(var.labels, local.required_labels)`.

The production minimum is enforced by validation of `environment` and `retention_days`. This protects against the tested input path; modifying the module source or changing resources outside this workflow could still alter the baseline.

### Outputs

| Output | Meaning |
| --- | --- |
| `bucket_url` | gs:// resource URL |
| `bucket_self_link` | Cloud Storage bucket self-link |
| `kms_key_id` | Resource ID of the customer-managed key |
| `compliance_attestation` | Structured summary of the configured baseline |

The consumers expose the module's attestation, bucket URL, and KMS key ID.

## Test environments and results

| Test ID | Consumer | Scenario | Expected | Observed |
| --- | --- | --- | --- | --- |
| GCS-01 | [compliant-gcs](../../primitives/compliant-gcs/main.tf) | dev; 30 days | Valid plan and deployment | PASS — four resources added and settings verified |
| GCS-02 | [compliant-gcs-prod](../../primitives/compliant-gcs-prod/main.tf) | prod; 365 days | Valid plan | PASS — four additions proposed; **not applied** |
| GCS-03 | [compliant-gcs-negative](../../primitives/compliant-gcs-negative/main.tf) | prod; 30 days | Reject insufficient retention | PASS — plan error; **not applied** |

The negative test produced the intended validation message:

```text
retention_days must be >= 365 when environment == "prod".
```

Although the failed execution displayed some proposed changes before reporting the error, the plan did not succeed and was not applied. A failure from an unrelated authentication or provider error would not count as a successful negative test.

## Development deployment: independent verification

After Terraform created the four development resources, Google Cloud CLI commands queried the bucket and key settings. The recorded observations are in [verification.txt](../../../evidence/lab-2-4/verification.txt).

| Configuration | Expected | Observed |
| --- | --- | --- |
| Default KMS key | Module-managed CMEK | Correct key reference configured |
| Public access prevention | enforced | enforced |
| Uniform bucket-level access | true | true |
| Versioning | true | true |
| Retention | 30 days | 2,592,000 seconds |
| Key purpose | ENCRYPT_DECRYPT | ENCRYPT_DECRYPT |
| Key rotation | 90 days | 7,776,000 seconds |
| Required labels | Project, environment, managed-by, compliance scope | All four values matched |
| Soft delete | Not explicitly configured by module | Default 7-day policy observed (604,800 seconds) |

### Structured attestation

The [attestation.json](../../../evidence/lab-2-4/attestation.json) file records the development module output:

```json
{
  "encryption_algorithm": "google-managed-cmek-aes256",
  "kms_rotation_period": "7776000s",
  "public_access_prevention": "enforced",
  "required_labels_present": true,
  "retention_period_days": 30,
  "uniform_access_enforced": true,
  "versioning_enabled": true
}
```

This is a useful machine-readable output for downstream evidence workflows. It is not an independent audit attestation: the encryption algorithm is a hardcoded string, retention comes from an input, and the label check tests presence rather than values. Independent CLI results provide separate corroboration of the observed configuration.

## Reproduction notes

From the repository root, inspect the module and consumer configurations before running Terraform. These commands describe the completed lab workflow, not a requirement to redeploy. Use only an authorized disposable project; the historical project IDs and bucket suffixes should be replaced with your own reviewed values if reproducing the exercise. Choose fresh suffixes for a new test, since prior KMS resources can retain metadata.

Prerequisites in the tested project: Google Cloud CLI authentication, ADC with the necessary cloud-platform consent, a configured quota project, billing enabled, and access to Cloud Storage and Cloud KMS APIs. No long-lived service account key file was created for this lab.

### Development consumer

```bash
terraform -chdir=terraform/primitives/compliant-gcs init
terraform -chdir=terraform/primitives/compliant-gcs validate
terraform -chdir=terraform/primitives/compliant-gcs plan -out=tfplan
```

Only the development plan was applied during the original run. Applying a new plan provisions real billable resources; do not run an apply simply to review this portfolio.

### Production plan-only test

```bash
terraform -chdir=terraform/primitives/compliant-gcs-prod init
terraform -chdir=terraform/primitives/compliant-gcs-prod plan -out=tfplan
```

Expected: a valid plan for four new managed resources, with production labels and 365 days of retention. Production was **not deployed**.

### Negative test

```bash
terraform -chdir=terraform/primitives/compliant-gcs-negative init
terraform -chdir=terraform/primitives/compliant-gcs-negative plan
```

Expected: nonzero exit status with the specific production retention validation message. Do not apply this configuration.

### Independent live verification

For an authorized development deployment that is still running:

```bash
BUCKET_URL=$(terraform -chdir=terraform/primitives/compliant-gcs output -raw bucket_url)
KMS_KEY_ID=$(terraform -chdir=terraform/primitives/compliant-gcs output -raw kms_key_id)
gcloud storage buckets describe "$BUCKET_URL" --format="yaml(uniform_bucket_level_access,public_access_prevention,labels,retention_policy,default_kms_key,versioning_enabled,soft_delete_policy)"
gcloud kms keys describe "$KMS_KEY_ID" --format="yaml(rotationPeriod,nextRotationTime,purpose)"
```

The historical development bucket was deleted; refer to the committed verification record rather than trying to query that bucket as a live resource.

## Evidence inventory

| Artifact | What it establishes |
| --- | --- |
| [plan.json](../../../evidence/lab-2-4/plan.json) | Development intended changes and module configuration |
| [attestation.json](../../../evidence/lab-2-4/attestation.json) | Development module output after deployment |
| [verification.txt](../../../evidence/lab-2-4/verification.txt) | Separate CLI observations of bucket and KMS configuration |
| [production-plan.txt](../../../evidence/lab-2-4/production-plan.txt) | Production plan with 365-day retention, not deployed state |
| [cleanup.txt](../../../evidence/lab-2-4/cleanup.txt) | Empty Terraform state, active bucket lookup failure, soft-delete entry, scheduled key destruction |

The negative validation message is documented above from the original terminal result; a standalone negative-test transcript is not in the committed evidence directory. Evidence files represent the original run and were preserved without modification.

## Troubleshooting and engineering observations

| Observation | Response / lesson |
| --- | --- |
| CLI login succeeded but ADC needed separate consent | Completed ADC authentication and configured the quota project for the selected lab project |
| Active project initially unset | Selected the intended lab project and checked billing linkage and permissions |
| Production consumer copied from dev retained dev setting | Corrected environment to prod and verified the three relevant inputs before planning |
| Negative test printed partial proposed resource actions | Treated the specific validation error as expected rejection, not a deployable plan |
| Default soft-delete behavior was not explicitly written in the module | Captured the observed seven-day policy and distinguished it from controls declared in code |
| Terraform destroy did not erase every cloud record immediately | Checked active bucket, soft-deleted buckets, key version lifecycle and Terraform state separately |

## Cleanup and cost management

Before deployment, Google Cloud trial billing and a monthly $1 budget alert were configured. The alert is monitoring, not a hard spending cap. Only development was applied.

| Cleanup check | Result |
| --- | --- |
| Terraform destroy | Four resources reported destroyed |
| Terraform state list | No remaining managed resources |
| Direct active bucket lookup | HTTP 404 |
| Soft-deleted bucket listing | Lab bucket still listed under default seven-day policy |
| KMS key version | DESTROY_SCHEDULED |
| Scheduled key destruction | January 26, 2027 UTC (as recorded at cleanup) |
| KMS key rotation schedule | Subsequent key query returned null for requested rotation fields |
| Object uploads | None |
| Final billing | Not independently verified |

The key and ring metadata may remain. The observed scheduled destruction date is a point-in-time record, not confirmation that destruction has already occurred. No further cloud deployment or cleanup action was performed while updating this README.

## Limitations and future engineering improvements

- The module enforces the tested input validation but does not include a policy gate for direct edits or out-of-band cloud changes.
- Production retention is explicitly unlocked (`is_locked = false`); the module is not a write-once or immutable audit vault.
- The KMS lifecycle allows destruction for lab cleanup. A production design requires review of destruction protection, recovery procedures and key lifecycle governance.
- Location compatibility is described by the interface but is not separately checked by a module variable validation.
- The algorithm string in the attestation is static; actual encrypted object behavior was not tested.
- Attestation retention is based on the requested input, and required-label presence alone cannot prove correct values. The independent CLI checks provide additional evidence.
- The rotation configuration was verified, but actual scheduled rotation, log retention, and end-to-end data recovery were not exercised.
- Development retention and access settings were independently verified; production verification is limited to its plan.
- Terraform state removal does not imply immediate permanent deletion of cloud data or KMS metadata.
- Evidence includes infrastructure and service account identifiers. Keep the repository private and screen the artifacts before sharing externally.

## Source and references

- [Module implementation](main.tf)
- [Variable contract](variables.tf)
- [Outputs](outputs.tf)
- [Official GRC Engineering Club Lab 2.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_04_terraform_modules_for_compliance.md)
- [Repository overview](../../../README.md)
- [Lab implementation and evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/f90d498000696a8da4afadb3f4aac9f97a0b6ab9)

Guided course implementation and practical control validation; not an assertion of enterprise production readiness or formal certification.
