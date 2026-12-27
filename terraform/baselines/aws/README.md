# Lab 5.2 — AWS Security Services Baseline

**Status:** Prepared for an isolated lab deployment. No live findings or successful deployment are claimed until independently observed.

This account-level Terraform configuration adapts the [CGE-P Lab 5.2 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/05_02_aws_security_services.md) to the lab account's `us-east-2` region. It declares a multi-region CloudTrail management-event trail, a dedicated encrypted/private log bucket and scoped delivery policy, and Security Hub CSPM with NIST SP 800-53 Rev 5 and AWS Foundational Security Best Practices. Optional AWS Config is intentionally not deployed to minimize costs and avoid account-level recorder conflicts.

| Service | Control-objective mapping | Intended evidence |
| --- | --- | --- |
| CloudTrail | AU-2, AU-12, AU-10 | Trail configuration, logging status and log-file validation setting |
| Security Hub CSPM | RA-5, SI-4 | Enabled standards and observed security findings |
| AWS Config | CM-2, CM-6, CM-8 | Not implemented or assessed in this lab |

These mappings are not a complete control assessment. CloudTrail management-event logging does not cover all API or data events. Enabling log-file validation does not itself establish successful digest validation. Findings are observations, not proof of full NIST compliance. Some standards rely on AWS Config, so checks may be incomplete without a recorder.

## Safe execution

1. Confirm you own the isolated lab account; check existing CloudTrail trails and Security Hub status in the configured home region. Stop if either already exists and review before changing account-level services. Do not import or remove pre-existing security services to run this exercise.
2. Refresh temporary AWS credentials, initialize Terraform, validate and generate a saved plan. Review all proposed additions before applying.
3. Apply only the reviewed plan after accepting potential charges; start a one-hour cleanup window immediately.
4. Verify CloudTrail logging and validation settings; confirm enabled standards and collect first-wave findings. If findings are delayed, stop the deployment rather than extending the cost window without approval.
5. Keep raw findings in a private local location and publish a redacted JSON evidence copy without AWS account IDs, resource ARNs, IP addresses or other sensitive infrastructure details.
6. Destroy only the Lab 5.2 workspace promptly; verify Security Hub and its standards are disabled and the lab trail/log bucket are gone. Preserve the earlier Lab 4.4 evidence vault and IAM role.
7. Commit source and sanitized evidence via a pull request and review the required pipeline check.

The dedicated trail log bucket declares `force_destroy = true` so Terraform can remove the lab's generated logs during cleanup. Do not use this setting for a production audit-log archive. The lab may incur CloudTrail/S3 and Security Hub charges; trial eligibility and actual billing are account-specific. A plan does not activate these services.

Deployment, findings, limitations and cleanup results will be documented after execution.
