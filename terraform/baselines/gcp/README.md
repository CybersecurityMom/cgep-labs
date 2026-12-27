# Lab 5.4 — GCP Security Services Baseline

**Execution date:** December 27, 2026 (US Eastern time)  
**Status:** Partially completed — identity federation and audit configuration deployed and verified; Organization Policy administration unavailable to the authenticated principal. Terraform reported all eight lab resources destroyed.

Adapted from the [CGE-P Lab 5.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/05_04_gcp_security_services.md). This exercise translates cloud security requirements into repeatable infrastructure, independent verification and documented exceptions.

## Results and control objectives

| Area | Illustrative NIST SP 800-53 Rev. 5 mapping | Observed result |
| --- | --- | --- |
| Workload Identity Federation (WIF) | AC-2, AC-3, IA-5 | PASS — GitHub OIDC exchanged for short-lived Google credentials and the authorized read-only bucket listing succeeded |
| No user-managed service account keys | IA-5 | PASS — key listing returned zero user-managed keys |
| Data Access audit configuration | AU-2, AU-12 | PASS — independent project IAM query returned ADMIN_READ, DATA_READ and DATA_WRITE for all three target services |
| Organization Policy | CM-6, AC-3 | BLOCKED — the project-level permission test returned none of the required create, update and delete permissions |
| Terraform cleanup | CM-8, CM-3 | Terraform reported eight destroyed; independent verification is recorded separately |

These are control-objective mappings rather than a formal certification claim.

## Architecture

```mermaid
flowchart LR
    A[Internal GitHub PR or main dispatch] --> B[GitHub OIDC]
    B --> C[GCP WIF provider]
    C --> D[Repository-scoped service account impersonation]
    D --> E[Read-only GCS list]
    E --> F[Workflow evidence artifact]
    G[Terraform] --> C
    G --> H[Data Access audit configurations]
```

The provider requires the intended GitHub repository name, immutable repository and owner IDs, the exact workflow path, and allowed event/subject combinations. Its service-account IAM grant matches the immutable repository ID. The demonstration uses a project Viewer role as in the course baseline: read-only but broader than the minimum permission for listing buckets. No service-account private key is created. The authentication action can create a temporary federated credentials configuration file; its post-step removes the file. That file is not a downloaded private service-account key.

The workflow restricts execution to same-repository pull requests or a manual dispatch on main, requires its three GitHub variables and uses pinned actions. No infrastructure is applied by the workflow.

## Deployment and verification

The project had an organization ancestor, enabled billing and usable application-default credentials. Its pre-lab project IAM auditConfigs response was null. Organization Policy administration had not yet been confirmed, so the optional controls were disabled for the saved plan.

Terraform created eight managed resources: one workload identity pool, one provider, one service account, one impersonation IAM member, one project Viewer IAM member, and three audit configurations.

| Service | ADMIN_READ | DATA_READ | DATA_WRITE |
| --- | --- | --- | --- |
| Cloud Storage | Enabled | Enabled | Enabled |
| Cloud KMS | Enabled | Enabled | Enabled |
| IAM | Enabled | Enabled | Enabled |

The independent IAM policy query confirmed all nine service/log-type combinations. This demonstrates configuration, not that individual data access events were generated, ingested or reviewed.

### Identity troubleshooting

The initial STS exchange was rejected by the provider's attribute condition. A targeted diagnostic decoded the GitHub OIDC payload in the runner and printed only selected non-secret identity claims, never the JWT or access token. GitHub's immutable subject format included both the owner and repository IDs; the original CEL condition matched the older name-only subject.

The Terraform condition was corrected to calculate the immutable subject, retaining the repository, numeric IDs, workflow and event constraints. A reviewed plan updated exactly one provider (0 added, 1 changed, 0 destroyed). The same workflow was rerun and succeeded.

- [Successful GitHub Actions run](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52179630342), attempt 2.
- Authentication, read-only GCS listing and artifact upload all passed.
- Listing returned zero buckets, which is a valid successful API response.
- Independent service-account key listing returned zero user-managed keys.
- [GitHub OIDC reference](https://docs.github.com/en/actions/reference/security/oidc) explains immutable subject claims.

### Organization Policy exception

The authenticated principal was tested against the existing project through Resource Manager's testIamPermissions API. None of `orgpolicy.policies.create`, `orgpolicy.policies.update` or `orgpolicy.policies.delete` was returned. The three optional Terraform controls remained disabled: uniform bucket-level access, disabling service-account key creation and required OS Login.

No organization permissions were granted or bypassed; no policy changes or service-account key creation attempt occurred. An organization exists, but the current principal lacks the tested administrative permissions. This distinction is why the lab is partial, not a full Organization Policy enforcement demonstration.

## Evidence

Relative to the repository root:

| File | What it demonstrates |
| --- | --- |
| [iam-policy.json](../../../evidence/lab-5-4/iam-policy.json) | Three service audit configurations |
| [wif-provider.json](../../../evidence/lab-5-4/wif-provider.json) | Corrected provider configuration and state |
| [wif-demo.json](../../../evidence/lab-5-4/wif-demo.json) | Successful federated API call and workflow provenance |
| [user-managed-key-count.txt](../../../evidence/lab-5-4/user-managed-key-count.txt) | Zero user-managed keys |
| [org-policy-permissions.json](../../../evidence/lab-5-4/org-policy-permissions.json) | Missing administrative authorization |
| [cleanup.txt](../../../evidence/lab-5-4/cleanup.txt) | Independent post-destroy verification |

## Reproduction and cost controls

Use only an authorized isolated lab project. Check for existing audit configurations (including all-services rules) before deploying because these Terraform resources are authoritative for each target service. Confirm no conflicting WIF identities or policies. Leave `enable_org_policy=false` unless appropriate permissions have been confirmed and existing policies reviewed. Review plans before applying. Set the three GCP variables from the project/provider/service-account outputs when running the workflow.

When done, review a destroy plan for the lab workspace and remove only its eight resources. The original audit configuration must be restored. Verify the empty state, absence of the service account and absence of an active lab WIF pool; soft-deleted pools may be visible. Remove the three lab variables so future unconfigured identity-demo jobs skip. Existing AWS gate credentials and vault configuration remain unchanged.

No paid upgrade, SCC Premium, VM, new storage bucket or KMS key was introduced. WIF and IAM are free; Data Access logging can incur charges beyond the free allotment, so the configuration was temporary. A budget alert is not a spending cap and final billing was not independently verified.

Do not upload raw tokens, private service-account keys, ADC files, state files or binary plans to this public educational repository.
