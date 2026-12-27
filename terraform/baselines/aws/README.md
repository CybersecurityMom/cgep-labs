# Lab 5.2 — AWS Security Services Baseline

**Aqueelah Emanuel · December 27, 2026 (US Eastern time)**

**Status: Partially completed.** The full configuration validated and planned successfully. CloudTrail was deployed, independently verified and cleaned up. Security Hub CSPM remains blocked by an explicit service control policy (SCP) denial; no Security Hub deployment was attempted and no live findings were captured. Optional AWS Config was not deployed. The AWS account stayed on its free plan.

## Purpose and implementation

This account-level Terraform configuration adapts the [CGE-P Lab 5.2 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/05_02_aws_security_services.md) to the lab account's `us-east-2` region. The intended baseline includes a multi-region CloudTrail management-event trail; a dedicated encrypted/private S3 log bucket with a delivery policy scoped to the precise trail ARN and account prefix; and Security Hub CSPM with NIST SP 800-53 Rev 5 and AWS Foundational Security Best Practices. Optional AWS Config was intentionally omitted to minimize costs and avoid account-level recorder conflicts.

```text
CloudTrail: management events + global events + multi-region trail
    |
    v
Dedicated S3 bucket: AES256 + public access block + scoped delivery policy

Security Hub CSPM: NIST SP 800-53 Rev 5 + FSBP
    |
    X  Explicit SCP deny at DescribeHub preflight
    (configuration and plan retained; deployment and findings deferred)
```

### Control mappings

| Service | Control-objective mapping | Evidence/limitation |
| --- | --- | --- |
| CloudTrail | AU-2, AU-12 — event logging and audit record generation | Multi-region and global management-event settings; active logging independently observed. Not all events or delivery were assessed. |
| CloudTrail log-file validation | AU-10 — non-repudiation support through signed log digests; AU-9 — audit information protection | Log-file validation enabled; delivered digest and signature validation not independently tested. |
| S3 log destination | SC-28 — protection at rest; AC-3 — access enforcement | AES256 and all four public access block flags verified. Delivery policy scopes the trail principal and resource path. |
| Security Hub CSPM | RA-5, SI-4 — vulnerability monitoring and system monitoring support | Both standards declared and planned; live service access blocked, no findings or control evaluations assessed. |
| AWS Config | CM-2, CM-6, CM-8 — configuration baseline, settings and inventory | Not deployed or assessed; some Security Hub checks rely on Config. |

These are lab-specific supporting control mappings, not proof that complete NIST requirements are satisfied.

## Execution and verification

Terraform 1.17.3 on macOS, AWS provider 5.100.0 and random provider 3.9.1. The initial preflight found zero existing trails. AWS authentication succeeded using temporary credentials. The nine-resource Terraform plan was valid, but a plan does not establish authorization to perform the corresponding creates.

| Stage | Expected | Observed |
| --- | --- | --- |
| Full baseline plan | 9 additions; no changes/deletions | PASS |
| Restricted CloudTrail-only target | 6 additions; no Security Hub resources | PASS |
| Apply reviewed targeted plan | Six resources created | PASS |
| Trail configuration | Multi-region, global service events, log-file validation all true | PASS |
| Trail status | IsLogging true | PASS |
| Event selectors | All read/write management events; no data resources | PASS |
| Log bucket encryption | AES256 | PASS |
| Log bucket access | All four public access block flags true | PASS |
| Security Hub DescribeHub | Authorized service preflight | BLOCKED: AccessDeniedException, explicit SCP deny |
| Destroy of lab workspace | 6 deletions; zero additions/changes | PASS |
| Independent teardown | Empty state; zero matching trails; zero matching buckets | PASS |

The six managed resources included a random naming identifier, S3 bucket, encryption configuration, public access block, bucket policy, and CloudTrail trail. Security Hub and both standards subscriptions were not created. Resource targeting was used deliberately for the exceptional case of a blocked account-level service, not as a general deployment method. No changes were made to the account plan or SCP, and no attempt was made to circumvent the denial.

### Reproduction and scope

For an authorized isolated account, initialize and validate the baseline, then review the full plan. Stop if Security Hub permissions cannot be verified. Do not import or remove a pre-existing security service solely for this lab. To reproduce the CloudTrail-only portion in a compatible account, following the preflight and reviewing every proposed resource, the following commands illustrate the exact targeted operation:

```bash
terraform -chdir=terraform/baselines/aws init
terraform -chdir=terraform/baselines/aws validate
terraform -chdir=terraform/baselines/aws plan -out=tfplan
terraform -chdir=terraform/baselines/aws plan \
  -target=aws_cloudtrail.mgmt -out=cloudtrail.tfplan
# Only after reviewing the targeted plan and checking cost/permissions:
terraform -chdir=terraform/baselines/aws apply cloudtrail.tfplan
# Capture verification evidence before teardown.
terraform -chdir=terraform/baselines/aws destroy
```

Review the destroy plan to ensure it contains only this lab's resources. The dedicated S3 bucket uses `force_destroy = true` to permit removal of lab-generated log objects; this is not appropriate for a production audit-log archive. The previous signed evidence vault and federated CI role were not part of this workspace's teardown. The test checked configuration and active logging; it did not wait for or verify historical log delivery or hourly digests.

## Evidence

| Artifact | What it records |
| --- | --- |
| [plan-summary.json](../../../evidence/lab-5-2/plan-summary.json) | Resource addresses and planned actions extracted from the full and targeted binary plans, without raw account identifiers |
| [cloudtrail-config.json](../../../evidence/lab-5-2/cloudtrail-config.json) | Multi-region, global events and log-file validation settings from the AWS API |
| [cloudtrail-status.json](../../../evidence/lab-5-2/cloudtrail-status.json) | Active logging status from the AWS API |
| [cloudtrail-selectors.json](../../../evidence/lab-5-2/cloudtrail-selectors.json) | Management-event selectors from the AWS API |
| [bucket-access.json](../../../evidence/lab-5-2/bucket-access.json) | Four public access restriction flags |
| [bucket-encryption.json](../../../evidence/lab-5-2/bucket-encryption.json) | Default AES256 encryption |
| [securityhub-restriction.json](../../../evidence/lab-5-2/securityhub-restriction.json) | Normalized record of observed CLI denial, omitting account/role/organization identifiers; not a Security Hub finding |
| [cleanup.txt](../../../evidence/lab-5-2/cleanup.txt) | Independent post-destroy state and AWS inventory checks |

The local Python validation confirmed five categories of CloudTrail/log-bucket settings and recorded the actual preflight restriction. Raw Terraform state, binary plans and security-sensitive account details are not intentionally published. The existing PR pipeline checks its established compliant-S3 fixture and signs that run's corresponding plan evidence; it does not independently test this Lab 5.2 deployment or sign the specific baseline evidence files.

## Cost and follow-up

The account stayed on its existing free plan; no plan upgrade, Security Hub enrollment, AWS Config recorder, or paid data-event configuration was requested. All six new resources were removed the same day and independently verified absent. Actual final billing was not inspected. The exact reason the SCP is attached was not independently confirmed; a free-plan restriction is a plausible explanation, not a proven one.

To complete the remaining course requirement, obtain an authorized suitable environment or an instructor-approved alternative. Capture actual NIST-mapped Security Hub findings only if the service becomes available. Do not fabricate findings, label a denied request as a successful security assessment, or treat this partial submission as a completed certification.
