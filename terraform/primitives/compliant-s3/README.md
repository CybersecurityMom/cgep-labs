# Lab 2.3 — Building Your First Compliant Resource

**Platform:** AWS · **Approach:** Infrastructure as Code · **Status:** Deployed, configuration verified, evidence captured, resources destroyed.

## Objective

Implement a standalone Terraform primitive for Amazon S3 with security settings aligned to selected NIST SP 800-53 control objectives. The exercise moves beyond a written control statement by translating the intended protection into cloud configuration, deploying it, checking the resulting settings through the AWS CLI, and preserving machine-readable evidence.

The design separates operational data from the destination for server access logs. It does not implement a complete audit program or prove that all organizational access and logging requirements are satisfied.

## Environment

| Component | Value |
| --- | --- |
| Terraform | 1.17.3 |
| AWS provider | 5.100.0 (constraint: ~> 5.0) |
| Random provider | 3.9.1 (constraint: ~> 3.6) |
| AWS CLI | v2.44.3 |
| Region | us-east-2 |
| AWS CLI profile | default |
| Test environment | dev |
| Project identifier | cgep-lab |

The account restricted regional services to us-east-2. The provider region was adjusted from the course default (us-east-1) to match the authorized lab environment.

## Architecture

```mermaid
flowchart LR
    T[Terraform primitive] --> D[Primary S3 data bucket]
    T --> L[Separate S3 log bucket]
    D -->|Configured server access logging| L
    D --- A[AES256 · versioning · public access blocked]
    L --- B[AES256 · public access blocked · log delivery ACL]
    T --> E[Plan JSON and deployed state JSON]
    C[AWS CLI] -->|Independent configuration checks| D
```

Bucket names use a common project/environment prefix and an optional suffix; a Terraform-generated random hexadecimal value is used by default. Provider-level default tags apply consistent project, environment, management, and compliance-scope metadata to taggable resources.

### Managed resources

| Terraform resource type | Count | Purpose |
| --- | ---: | --- |
| `random_id` | 1 | Generate a bucket-name suffix |
| `aws_s3_bucket` | 2 | Data storage and separate log destination |
| `aws_s3_bucket_server_side_encryption_configuration` | 2 | Explicit AES256 encryption |
| `aws_s3_bucket_public_access_block` | 2 | Block public ACLs and policies, ignore public ACLs, restrict public buckets |
| `aws_s3_bucket_versioning` | 1 | Enable primary bucket versioning |
| `aws_s3_bucket_ownership_controls` | 1 | Set log bucket ownership mode to BucketOwnerPreferred |
| `aws_s3_bucket_acl` | 1 | Configure log-delivery ACL after ownership controls |
| `aws_s3_bucket_logging` | 1 | Send primary bucket access logs to a separate bucket under access-logs/ |
| **Total** | **11** | Includes configuration objects and one local random identifier |

## NIST SP 800-53 control mapping and verification

| Control | Configuration implementation | Observed result / assessment boundary |
| --- | --- | --- |
| SC-28 — Protection of information at rest | Explicit AES256 default encryption for both buckets | Primary bucket encryption independently returned AES256; object-level encryption through an upload was not tested |
| AC-3 — Access enforcement | All four S3 public-access-block settings enabled on each bucket | All four primary bucket settings independently returned true; complete IAM authorization was not evaluated |
| CM-6 — Configuration settings | Provider default tags and versioning on primary bucket | Primary versioning independently returned Enabled; tags are present in Terraform evidence |
| AU-3 — Content of audit records | S3 server access logging configured on primary bucket | Logging target and prefix independently verified; actual record content and delivery were not tested |
| AU-6 — Audit record review, analysis and reporting | Dedicated log destination separates audit-related data from primary data | Destination independently verified; no audit review, analysis, or alerting workflow was exercised |

These settings support selected aspects of the controls; they do not establish full NIST SP 800-53 compliance.

## Source files

| File | Responsibility |
| --- | --- |
| [main.tf](main.tf) | Terraform/provider settings, tags, naming, data and log buckets, security configurations |
| [variables.tf](variables.tf) | Typed deployment inputs and input validation |
| [outputs.tf](outputs.tf) | Resource identifiers and encryption attestation |

### Inputs

| Variable | Type | Required | Description |
| --- | --- | --- | --- |
| `project_name` | string | Yes | 3–21 lowercase alphanumeric/hyphen characters beginning with a letter |
| `environment` | string | Yes | One of dev, staging, prod |
| `bucket_suffix` | string | No | Optional unique suffix; empty string uses generated random value |

### Outputs

| Output | Meaning |
| --- | --- |
| `bucket_arn` | ARN of the primary bucket |
| `bucket_name` | Primary bucket name |
| `log_bucket_arn` | ARN of the log destination |
| `encryption_algorithm` | Algorithm read from the Terraform-managed primary encryption configuration |

## Test execution and results

| Test | Method | Expected | Observed |
| --- | --- | --- | --- |
| S3-01 | Terraform init and validate | Configuration initializes and validates | PASS |
| S3-02 | Terraform plan | Only intended lab resources planned | PASS — 11 additions |
| S3-03 | Terraform apply | Planned resources created | PASS — 11 added |
| S3-04 | AWS CLI get-bucket-encryption | SSEAlgorithm AES256 | PASS |
| S3-05 | AWS CLI get-bucket-versioning | Status Enabled | PASS |
| S3-06 | AWS CLI get-public-access-block | All four settings true | PASS |
| S3-07 | AWS CLI get-bucket-logging | Dedicated log bucket with access-logs/ prefix | PASS |
| S3-08 | Terraform destroy and independent lab-bucket listing | Terraform resources removed and no matching buckets remain | PASS — 11 destroyed; matching bucket list empty |

Tests were conducted in the development lab account. The plan and state snapshots preserve the proposed and deployed state at the time of the exercise. AWS CLI verification results and cleanup were observed during execution and summarized here; raw AWS CLI transcripts are not separately stored in the evidence directory.

## Reproduction notes

These commands describe the completed workflow for an authorized disposable lab account. They are not instructions to deploy again just to view this portfolio. Review the account, region, names, cost and existing resources before any new run. Do not use a production account.

From the repository root, enter the lab workspace:

```bash
cd terraform/primitives/compliant-s3
terraform init
terraform validate
aws sts get-caller-identity --profile default --region us-east-2
```

The tested AWS provider required credentials to be exported into the current shell after browser-based AWS CLI authentication. When needed, the following uses the authorized default profile without displaying the credentials:

```bash
eval "$(aws configure export-credentials --profile default --format env)"
```

Review a plan:

```bash
terraform plan -var="project_name=cgep-lab" -var="environment=dev" -out=tfplan
```

The original run reviewed the plan and applied it with `terraform apply tfplan`. A new apply creates live cloud resources and is not required for reviewing the saved artifacts.

### Independent verification during a live run

The following read-only commands require a deployed lab bucket and valid credentials. They will not verify the historical bucket after its deletion.

```bash
BUCKET=$(terraform output -raw bucket_name)
aws s3api get-bucket-encryption --bucket "$BUCKET" --profile default --region us-east-2
aws s3api get-bucket-versioning --bucket "$BUCKET" --profile default --region us-east-2
aws s3api get-public-access-block --bucket "$BUCKET" --profile default --region us-east-2
aws s3api get-bucket-logging --bucket "$BUCKET" --profile default --region us-east-2
```

Expected configuration: AES256, versioning Enabled, all four public access block settings true, and logging directed to the lab's separate log bucket under access-logs/.

### Evidence capture

The original run exported the reviewed binary plan with `terraform show -json tfplan` and the deployed state with `terraform show -json` **before teardown**. The committed files are historical snapshots; do not overwrite them with empty post-destroy state.

| Artifact | Contents and purpose |
| --- | --- |
| [plan.json](../../../evidence/lab-2-3/plan.json) | Proposed resource actions, configuration, input values and planned outputs |
| [state.json](../../../evidence/lab-2-3/state.json) | Recorded deployed resources and outputs before destruction |

## Issues encountered and resolutions

| Issue | Resolution | Engineering takeaway |
| --- | --- | --- |
| Account home-region restriction | Changed region from us-east-1 to us-east-2 and used matching AWS CLI region | Account and provider configuration must agree |
| Terraform could not discover browser-login credentials | Exported temporary credentials from the configured CLI profile into the active shell | A working AWS CLI session does not guarantee provider credential compatibility |
| Temporary token expired before cleanup | Cleared expired environment credentials, reauthenticated and exported fresh credentials | Check session validity before lifecycle operations |
| Initial destruction prompt was cancelled | Confirmed resources remained through state listing; reran cleanup with valid credentials and explicitly confirmed | Copying an expected output is not the same as authorizing an operation; verify the result |

## Cleanup and cost management

Terraform ultimately reported **11 resources destroyed**. A subsequent AWS CLI bucket query filtered to the lab naming prefix returned an empty array. The temporary AWS credential environment variables were cleared. No resources were redeployed for this documentation update.

The exercise used a lab account with a free-plan approach and same-day cleanup. Empty buckets and low-volume testing were intended to minimize costs; final billing was not independently checked.

## Limitations and improvements

- Logging configuration was verified, not actual log delivery, record content, audit analysis, or alerting.
- Independent verification focused on the primary bucket; encryption and public restrictions on the log bucket are supported by Terraform configuration/state evidence.
- Public access block is not a complete least-privilege IAM assessment.
- The lab uses an ACL-based log-delivery design; a production design would need its own review of authorization, dependency ordering, and current service recommendations.
- Versioning supports recovery but does not implement immutable retention or a complete backup and restoration strategy.
- Terraform JSON can expose identifiers and sensitive values. Preliminary pattern screening is not a guarantee of safe publication; retain this evidence privately.
- Actual ongoing control effectiveness and final cloud billing have not been evaluated.

## References

- [Official GRC Engineering Club Lab 2.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/02_03_first_compliant_resource.md)
- [Repository overview](../../../README.md)
- [Lab implementation and evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/4e7160161b018292bff07cd821f483886d14d3a6)

Guided course implementation and hands-on lab evidence; not a formal compliance certification.
