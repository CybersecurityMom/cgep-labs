# Lab 5.4 — GCP Security Services Baseline

**Status:** Prepared, not yet deployed or verified.

Adapted from the [CGE-P Lab 5.4 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/05_04_gcp_security_services.md). The intended baseline includes GitHub Actions Workload Identity Federation (WIF), three project-level Data Access audit configurations, and optional preventive Organization Policy constraints. The optional Organization Policy controls default to disabled until an organization and authorization have been confirmed. No new paid organization, SCC Premium enrollment, service-account key, virtual machine, VM workload, KMS key or storage bucket is required for this lab.

| Area | Control-objective mapping | Intended evidence |
| --- | --- | --- |
| Organization Policy (optional) | CM-6, AC-2, AC-3 | Three preventive constraints and authorized enforcement test only when eligible |
| WIF | AC-2, AC-3, IA-5 | Repository- and workflow-constrained GitHub OIDC trust and read-only API test |
| Data Access audit config | AU-2, AU-12 | IAM auditConfigs for Cloud Storage, Cloud KMS and IAM |

The WIF condition restricts the repository by name and immutable GitHub repository/owner IDs, the specific demo workflow and allowed events. The service account receives the course's project Viewer role (read-only but broader than minimum necessary). The GitHub workflow permits internal PRs and a manual run on the main branch only; it does not run without the three configured repository variables. It uses pinned actions and ephemeral federated credentials rather than a long-lived JSON service-account key. The auth action can create a temporary credentials configuration file that is cleaned up by its post-step; this isn't a downloaded private service-account key.

## Safe execution

- Confirm the intended project, organization hierarchy, valid ADC and billing/free-tier access. Stop if there are existing audit configurations for the three targeted services or an overlapping all-services configuration; per-service Terraform resources are authoritative and must not remove pre-existing audit controls.
- Enable only the required APIs that are available within the existing project arrangement. No billing-plan upgrade.
- If the project has no Organization, retain `enable_org_policy=false` for plan and destroy; do not attempt the service-account key creation test or provision SCC.
- Initialize, validate, save and inspect the plan before applying. Confirm expected resources are limited to the five WIF/IAM and three audit configuration objects for the no-organization path.
- Verify the exact audit configurations, WIF provider status and scoped binding. Configure the GitHub repository variables `GCP_PROJECT_ID`, `GCP_WIF_PROVIDER` and `GCP_WIF_SERVICE_ACCOUNT` with Terraform outputs, then open the PR for the demo run. These identifiers are not service-account key material.
- Capture the read-only demonstration outcome and IAM audit configuration evidence without exposing resource identifiers or raw access tokens.
- Promptly destroy the lab-owned resources after the demonstration and check residual scope (including soft-deleted identity pool). Remove the three lab-specific GitHub variables so unconfigured future demo jobs skip; leave the existing AWS GRC gate and vault unchanged.

IAM/WIF API usage is free. Cloud Logging has a monthly free allotment, but additional log ingestion, extended retention and existing project activity may incur charges. Verify account eligibility and cleanup rather than assuming zero charges. The audit configuration is temporary and restricted to the isolated lab project; this is not an instruction to disable established organizational monitoring.

Implementation results, evidence and limitations will be updated after the lab is run.
