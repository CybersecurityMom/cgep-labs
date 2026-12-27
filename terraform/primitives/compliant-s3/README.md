# Lab 2.3 — First Compliant S3 Resource

This Terraform module provisions two AWS S3 buckets with security configurations mapped to NIST SP 800-53 controls.

## Control Mappings

- SC-28: AES256 encryption at rest.
- AC-3: All four public access restrictions enabled.
- CM-6: Required resource tags and primary bucket versioning.
- AU-3: S3 server access logging configuration.
- AU-6: Separate audit logging destination.

## Deployment Results

- AWS Region: us-east-2
- Terraform validation: Passed
- Terraform plan: 11 resources planned
- Terraform apply: 11 resources added successfully
- Encryption and versioning independently verified using AWS CLI.

## Evidence

- evidence/lab-2-3/plan.json
- evidence/lab-2-3/state.json

## Implementation Notes

The AWS account required us-east-2 instead of the original lab region, us-east-1.

Temporary AWS credentials were exported to the shell to resolve Terraform provider authentication compatibility.

These configurations support the mapped controls but do not establish full NIST compliance.

## Independent AWS CLI Verification

| Control Mapping | Configuration Tested | Result |
|---|---|---|
| SC-28 | AES256 encryption at rest | PASS |
| CM-6 | Primary bucket versioning enabled | PASS |
| AC-3 | All four public access restrictions enabled | PASS |
| AU-3 | Server access logging configured | PASS |
| AU-6 | Separate logging destination configured | PASS |

All four AWS CLI configuration tests returned the expected results.

Actual log delivery and audit review were not tested.

Preliminary evidence screening returned no matches for the selected credential and account identifier patterns.
