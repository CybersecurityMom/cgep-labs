# Lab 3.3 — Writing Compliance Policies in Rego

**Platform:** Google Cloud · **Approach:** Policy as Code (PaC), automated unit testing, plan-only integration testing · **Status:** Executed and evidence committed, December 27, 2026.

## Objective

Translate selected NIST SP 800-53 requirements into executable rules that inspect proposed infrastructure, identify specific configuration deficiencies, and provide actionable feedback before deployment. The exercise builds on the Terraform and cloud control experience in Labs 2.3 and 2.4 and the evidence practices in Lab 2.5.

This is a guided educational implementation with additional before-and-after evidence. It applies software testing methods to governance requirements: define expectations, exercise positive and negative cases, evaluate actual planned configuration, remediate failures, and retain the results.

## Results at a glance

| Metric | Verified from the saved GitHub evidence |
| --- | --- |
| Policy files | 3 |
| Unit tests passed | 8 of 8 |
| Intentional violations detected | 4 of 4 |
| Violations in corrected plan under tested rules | 0 |
| Proposed resources in each plan | 8 |
| Cloud resources applied | None (plan-only workflow) |

The term "PASS" describes a test meeting its expected result. A successful negative test therefore means a bad configuration was detected. An empty deny set means no violation was found by these particular rules; it is not a formal determination of NIST compliance.

## Test environment

| Component | Observed version or setting |
| --- | --- |
| OPA | 1.23.3 |
| Rego | v1 |
| Platform | darwin/arm64 |
| Terraform | 1.17.3 |
| Google provider version constraint | ~> 5.0 |
| GCP region | us-central1 |
| Execution | Terraform plan and OPA evaluation only |

See [opa-version.txt](../evidence/lab-3-3/opa-version.txt) for the recorded tool version. Both saved plans record the Terraform version and the resource-change actions.

## Architecture

```mermaid
flowchart LR
  A[Original Terraform fixture] --> B[Plan JSON]
  C[Corrected Terraform fixture] --> D[Plan JSON]
  E[Synthetic positive and negative inputs] --> F[OPA unit tests]
  B --> G[SC-28, AC-3, CM-6 policies]
  D --> G
  G --> H[Original: four deny messages]
  G --> I[Corrected: empty deny sets]
  F --> J[GitHub evidence]
  H --> J
  I --> J
```

The OPA rules consume the plan's `planned_values.root_module.resources` and, for specified resource types, its immediate child modules. Each relevant deny message identifies the control and offending resource address. Policies have metadata describing control ID, framework, severity, and remediation.

## Policy catalog

| Control | File / package | Severity | Rule and remediation |
| --- | --- | --- | --- |
| SC-28 — Protection of information at rest | [sc28_encryption.rego](sc28_encryption.rego) · `compliance.sc28` | High | Require a GCS encryption block with a nonempty/non-null key when known; add a customer-managed KMS key reference where missing |
| AC-3 — Access enforcement | [ac3_no_public.rego](ac3_no_public.rego) · `compliance.ac3` | Critical | Require uniform bucket access and enforced public access prevention; deny exact management ports 22/3389 for listed public IPv4 source values; restrict access and narrow firewall sources |
| CM-6 — Configuration settings | [cm6_required_tags.rego](cm6_required_tags.rego) · `compliance.cm6` | Medium | Require project, environment, managed_by and compliance_scope labels on supported resources; add missing label keys |

The severity values follow the course policy metadata, not a formal risk-rating assessment for a real organization.

### How the policies decide

**SC-28:** Checks Google Cloud Storage buckets at the root and immediate child-module levels. An omitted or empty encryption block is denied. An explicitly empty or null key is also denied. Because a planned KMS key ID may be unknown until apply, a nonempty block with an omitted key field is accepted provisionally. This does not independently verify the key reference or prove actual customer-managed encryption.

**AC-3:** Both bucket settings must match the baseline. The firewall check examines root-level ingress rules with source values 0.0.0.0/0 or the literal wildcard and exact ports 22 or 3389. The tested example is SSH on port 22. This is a narrow access configuration check, not an evaluation of IAM authorization or actual network reachability.

**CM-6:** Computes the set of provided label keys, subtracts it from the required set, and reports missing keys. The rule targets storage buckets, compute instances and compute disks at the root and immediate child-module levels. It does not validate the label values or cover every possible taggable resource.

## Unit test coverage

| Test | Expected behavior | Observed |
| --- | --- | --- |
| SC28-01 — test_compliant_passes | Bucket with a CMEK reference produces no deny | PASS |
| SC28-02 — test_noncompliant_fails | Missing CMEK produces SC-28 finding naming the resource | PASS |
| AC3-01 — test_compliant_bucket_passes | Baseline bucket produces no deny | PASS |
| AC3-02 — test_public_bucket_fails | Insufficient access restrictions produce AC-3 finding | PASS |
| AC3-03 — test_open_management_port_fails | Public ingress on port 22 produces AC-3 finding | PASS |
| CM6-01 — test_complete_passes | All four required label keys produce no deny | PASS |
| CM6-02 — test_partial_fails | Incomplete label set produces CM-6 finding | PASS |
| CM6-03 — test_no_labels_fail | Omitted label map produces CM-6 finding | PASS |

All eight results are available in the machine-readable [OPA test evidence](../evidence/lab-3-3/opa-test-results.json). No failure, error or skipped-test fields were present in the eight recorded results. The tests verify selected expected messages and quiet behavior on compliant examples; they do not test every possible policy input or edge case.

## Plan-level integration testing

The lab retains two separate fixtures so that the original deficiencies and corrected configuration can both be reproduced. Each proposes eight resources: four GCS buckets, a Cloud KMS key ring and key, a compute network and firewall rule. None were applied.

| Fixture | Source | Recorded plan | Recorded findings |
| --- | --- | --- | --- |
| Original | [main.tf](../terraform/primitives/policy-fixture/main.tf) | [Noncompliant plan](../evidence/lab-3-3/noncompliant-plan.json) | [Noncompliant results](../evidence/lab-3-3/noncompliant-results.json) |
| Remediated | [main.tf](../terraform/primitives/policy-fixture-remediated/main.tf) | [Remediated plan](../evidence/lab-3-3/remediated-plan.json) | [Remediated results](../evidence/lab-3-3/remediated-results.json) |

The saved plan evidence describes proposed creations, not existing cloud resources. The deliberately insecure original fixture is for evaluation only and must not be applied. The corrected fixture also remains plan-only.

### Before-and-after findings

| Resource address | Control | Original finding | Remediation |
| --- | --- | --- | --- |
| google_storage_bucket.bad_no_cmek | SC-28 | Encryption block omitted | Added default KMS key reference |
| google_storage_bucket.bad_public | AC-3 | Uniform access false; public access prevention inherited | Set uniform access true and prevention enforced |
| google_storage_bucket.bad_no_labels | CM-6 | Four required labels absent | Added project, environment, managed_by, compliance_scope |
| google_compute_firewall.open_ssh | AC-3 | Ingress SSH on port 22 from 0.0.0.0/0 | Changed to illustrative private source 10.0.0.0/24 |

The corrected SSH source is a test value, not an approved production management network. The original course guide's remediation list explicitly corrects the three bucket findings; this implementation also corrects the public firewall finding so that all four findings clear. The original resource names are retained for address-level comparison. The baseline bucket produced no finding from any of the three policies.

| Rule | Original | Remediated |
| --- | ---: | ---: |
| SC-28 | 1 | 0 |
| AC-3 | 2 | 0 |
| CM-6 | 1 | 0 |
| **Total** | **4** | **0** |

The exact corrected evaluation output was:

```json
{
  "AC-3": [],
  "CM-6": [],
  "SC-28": []
}
```

No cloud state was created or used for this assessment, and no runtime configuration or encryption was independently verified.

## Reproduce from committed evidence

From the repository root, with OPA installed:

```bash
opa version
opa check policies/
opa test -v policies/
```

Evaluate the original plan:

```bash
opa eval -d policies \
  -i evidence/lab-3-3/noncompliant-plan.json \
  --format pretty \
  '{"SC-28": data.compliance.sc28.deny, "AC-3": data.compliance.ac3.deny, "CM-6": data.compliance.cm6.deny}'
```

Evaluate the corrected plan:

```bash
opa eval -d policies \
  -i evidence/lab-3-3/remediated-plan.json \
  --format pretty \
  '{"SC-28": data.compliance.sc28.deny, "AC-3": data.compliance.ac3.deny, "CM-6": data.compliance.cm6.deny}'
```

These checks need neither a live cloud deployment nor a new Terraform plan. To reproduce the plans themselves, use an authorized GCP project and working ADC, initialize the relevant fixture, and run `terraform plan -out=tfplan -var="gcp_project=YOUR_PROJECT_ID"` followed by `terraform show -json tfplan`. Keep fresh results separate from the historical evidence. **Never apply either fixture.**

An OPA evaluation command returning exit status zero does not by itself mean the deny sets are empty. Lab 3.4 will introduce an enforcement gate using those policy decisions.

## Evidence inventory

| Artifact | Purpose |
| --- | --- |
| [opa-version.txt](../evidence/lab-3-3/opa-version.txt) | Tool version and platform |
| [opa-test-results.json](../evidence/lab-3-3/opa-test-results.json) | Machine-readable unit-test outcomes |
| [noncompliant-plan.json](../evidence/lab-3-3/noncompliant-plan.json) | Original planned configuration with intentional defects |
| [noncompliant-results.json](../evidence/lab-3-3/noncompliant-results.json) | Four identified control findings |
| [remediated-plan.json](../evidence/lab-3-3/remediated-plan.json) | Corrected planned configuration |
| [remediated-results.json](../evidence/lab-3-3/remediated-results.json) | Empty deny sets for all three policies |

The evidence was generated during the lab and committed before README drafting. The saved JSON results and both plans were reviewed independently through GitHub for the documentation update; the local OPA tests were not rerun remotely.

## Troubleshooting and engineering lessons

- When the lab was scaffolded, testing the entire policy directory produced four empty-module parse errors because the other policies and tests were still blank. The completed SC-28 files were tested in isolation first; after writing the remaining four files, the entire eight-test suite passed.
- Terraform key references can be unknown at plan time. The policy's provisional acceptance avoids incorrectly denying the tested plan solely because the key ID is omitted, but it must not be interpreted as proof of deployed CMEK.
- A successful unit test checks whether the policy matches the expected decision. It does not guarantee exhaustive coverage.
- The two-fixture approach preserves the original negative case and the fixed plan without changing historical outputs or deploying insecure test infrastructure.
- Since the lab never applied either plan, there was no lab infrastructure to tear down. Plan JSON may contain project identifiers and configuration data, so this repository remains private.

## Limitations and extension opportunities

- The rules inspect root resources and, where implemented, only immediate child modules; they do not recursively inspect arbitrary module nesting. Root-level firewall rules are the only firewall resources currently assessed.
- SC-28 accepts an encryption block with an omitted key field (such as [{}]); it does not differentiate all unknown, intentionally missing, or invalid keys. Stronger enforcement should check configuration references and unknown-value metadata, then verify the actual key after deployment.
- The AC-3 firewall policy checks literal public IPv4 source values and exact string management ports. It does not handle port ranges, missing/all ports, all-protocol exposure, IPv6 public ranges, every source-selector pattern, or a complete network security assessment. Port 3389 is in the rule but was not separately tested. No allowed private firewall unit fixture was added; the corrected real plan provides the negative-to-clean comparison.
- CM-6 validates label keys, not correctness or nonemptiness of values. Compute-instance and compute-disk branches are defined but not separately exercised in the committed unit fixtures.
- A missing, malformed or incomplete plan may omit resources rather than return violations. A future gate should validate the plan schema and fail closed on evaluation errors or unsupported input, rather than treating an empty result as proof of compliance.
- Deny messages identify controls and resources; the course remediation guidance is captured in policy metadata and this README. Detailed per-message remediation and nested-policy coverage are opportunities for extension.
- The scope is plan-time assessment; no real network, bucket or KMS resources were created, and no complete NIST SP 800-53 assessment or cloud cost verification was performed.

## References

- [Official GRC Engineering Club Lab 3.3 guide](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/03_03_writing_compliance_policies_rego.md)
- [Open Policy Agent documentation](https://www.openpolicyagent.org/docs/)
- [Repository overview](../README.md)
- [Implementation and evidence commit](https://github.com/CybersecurityMom/cgep-labs/commit/9b26b9746dc5e4c5a961bfd844e1f95040e512eb)

Next: Lab 3.4 adds AWS variants and integrates policy checks with a fail-closed Terraform workflow.
