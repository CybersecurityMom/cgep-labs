# Lab 2.4 - Terraform Modules for Compliance

## Objective

Build a reusable Google Cloud Storage Terraform module that
incorporates security requirements and prevents noncompliant
production retention configurations.

## Environment

- Terraform: 1.17.3
- Google provider: 5.45.2
- Google Cloud region: us-central1
- Authentication: Application Default Credentials
- Development retention: 30 days
- Production retention requirement: 365 days

## NIST SP 800-53 Control Mapping

| Control | Implementation |
|---|---|
| SC-12 | Customer-managed encryption key |
| SC-13 | Cryptographic protection and key rotation |
| SC-28 | Default CMEK for storage encryption |
| AC-3 | Uniform access and public access prevention |
| AU-11 | Configurable object retention |
| CM-6 | Required configuration labels |

These implementations support the identified controls.
They do not establish full NIST SP 800-53 compliance.

## Test Results

| Test | Scenario | Result |
|---|---|---|
| GCS-01 | Development with 30-day retention | PASS |
| GCS-02 | Production with 365-day retention | PASS - plan only; not deployed |
| GCS-03 | Production with 30-day retention | PASS - rejected |

Four development resources were successfully deployed.

The negative test rejected the production configuration
because its retention period was below 365 days.

## Independent Verification

Google Cloud CLI queries confirmed:

- Customer-managed encryption key configured
- Public access prevention enforced
- Uniform bucket access enabled
- Object versioning enabled
- All four required label values correct
- Retention period of 2592000 seconds
- Key rotation period of 7776000 seconds
- Key purpose of ENCRYPT_DECRYPT

## Additional Finding

Google Cloud configured a default seven-day soft-delete policy.
This setting was not explicitly declared in the module.

## Limitations

- Terraform attestation is not independent audit evidence.
- Encryption algorithm output is a hardcoded string.
- Attested retention is derived from an input variable.
- The attestation checks required label presence, not values.
- Production retention locking is not enforced.
- Object-level encryption was not tested through data uploads.
- Evidence contains infrastructure identifiers and is intended
  for a private repository.
- Cross-variable validation requires Terraform 1.9 or later,
  although the course declares a minimum version of 1.6.

## Evidence

- evidence/lab-2-4/plan.json
- evidence/lab-2-4/attestation.json
- evidence/lab-2-4/verification.txt

## Cost Management

Google Cloud free trial and a monthly $1 budget alert were
configured before deployment.

Only the development environment was deployed.
Terraform destruction completed successfully: four resources destroyed.

## Cleanup Verification

- Terraform reported four resources destroyed.
- Terraform state contained no remaining managed resources.
- Direct bucket lookup returned HTTP 404.
- The soft-deleted bucket remains under the seven-day policy.
- KMS key version state: DESTROY_SCHEDULED.
- Scheduled key destruction: 2027-01-26 UTC.
- KMS key and key ring metadata may remain.
- No objects were uploaded during the lab.
- Final billing has not been independently verified.

Cleanup verification distinguishes Terraform state removal
from actual cloud resource lifecycle behavior.
