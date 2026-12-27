# CGE-P implementation writeup

## Lab 4.4 — Evidence Management and Chain of Custody

**Aqueelah Emanuel · December 27, 2026 (US Eastern time)**

This guided implementation builds upon the [Lab 2.5 evidence vault](terraform/primitives/evidence-vault/README.md), [Lab 3.4 policy gate](policies/README.md) and [Lab 4.3 CI integration](terraform/primitives/oidc-trust/README.md). The goal is to make an audit record independently verifiable: which workflow produced it, whether the bytes changed, when signing occurred, and whether the exact stored version remains protected.

### Architecture and data flow

```text
Pull request
    |
    v
GitHub Actions (OIDC authentication to AWS)
    |
    +--> Terraform plan (no apply)
    +--> Conftest policies and tfsec scan
    +--> Collect five evidence artifacts and execution metadata
    |
    v
SHA-256 digest + Cosign keyless signature (Sigstore)
    |
    v
S3 Object Lock vault / runs/<run_id>/attempt-<attempt>/
    |
    +--> evidence-<run>-<attempt>-<commit>.tar.gz
    +--> evidence-<run>-<attempt>-<commit>.tar.gz.sha256
    +--> evidence-<run>-<attempt>-<commit>.tar.gz.sig.bundle
    +--> receipt.json
    |
    +--> Exact receipt version and receipt copied to Actions artifact
    |
    v
Independent verifier: exact versions + hash + signature
+ signed metadata + retention --> CHAIN INTACT or nonzero exit
```

The workflow uses the pre-existing IAM role `cgep-grc-gate` and its temporary federated credentials. For this lab a separate inline policy named `vault-write` was added: `s3:PutObject` limited to objects beneath the vault's `runs/` prefix. The role retains its earlier managed read-only policy; neither the existing trust configuration nor that broad read scope is a complete production least-privilege design. No permanent AWS access key or Cosign private signing key is created for CI. The vault's seven Terraform resources were recreated with default one-day GOVERNANCE retention, versioning, encryption and public access restrictions. The lab account uses `us-east-2`.

### Four chain-of-custody properties

| Property | Mechanism and artifact | Observed evidence | Scope and limitation |
| --- | --- | --- | --- |
| Authenticity | Cosign signature bundle, keyless certificate, expected GitHub workflow URI and GitHub OIDC issuer | `Verified OK`; exact workflow identity verified by Cosign; signed metadata agrees with receipt | Identifies a workflow execution, not a human approval or a proof the workflow code is trustworthy |
| Integrity | SHA-256 of compressed evidence archive, hash sidecar, receipt digest, signature over original archive bytes | Hash match and signature pass; altered local archive rejected with SHA mismatch | Establishes byte integrity relative to signed artifact, not completeness or truth of every claim within it |
| Timeliness | Sigstore signing/verification materials, including transparency-log timestamp; signed run ID, attempt, commit and workflow reference | Cosign verified the signature bundle; signed run metadata matched the receipt; run independently visible in GitHub Actions | Signing-time validity is verified through Cosign; no separate clock or timestamp comparison was performed |
| Preservation | Version-specific S3 receipts, S3 Object Lock GOVERNANCE retention check for four versions | Verifier reported active governance retention on all four retrieved objects | Protection is time-limited and authorized governance bypass is possible; expiration is not automatic deletion |

The exact workflow URI for the demonstrated PR is `https://github.com/CybersecurityMom/cgep-labs/.github/workflows/grc-gate.yml@refs/pull/4/merge`. The verifier constructs this identity from the supplied PR number and the fixed expected repo/workflow, rather than trusting arbitrary certificate subjects or the receipt alone. For the lab's PR workflow, the run/attempt identifiers and exact receipt version come from an independently located GitHub Actions artifact. The receipt is not separately signed; the archive is. Its signed metadata, digest and signature constrain receipt claims, while the supplied version pins the receipt lookup.

### Test record

- **Positive control:** [GitHub Actions run 52174543876](https://github.com/CybersecurityMom/cgep-labs/actions/runs/52174543876), attempt 1, [pull request #4](https://github.com/CybersecurityMom/cgep-labs/pull/4), initial implementation commit `bea1a56`. GitHub reports a successful job: Terraform plan, Conftest, tfsec, sign-and-upload, artifact upload, PR comment and final enforcement. No source Terraform resources applied.
- **Independent read-back:** The versioned receipt and receipt VersionId were downloaded from the Actions artifact and used by the local Mac verifier. Exact-version AWS downloads, SHA-256, Cosign signature/identity, signed metadata and four active retention checks passed. The final output was `CHAIN INTACT`.
- **Negative control:** The verifier's `--tamper` mode appended bytes only to its temporary local copy before hashing. The hash comparison failed and returned nonzero. The original object was not altered, overwritten or deleted.
- **Evidence artifact:** `grc-evidence-52174543876`, GitHub artifact ID 18000559399, size 5,230 bytes as returned by the GitHub API. Its configured retention is 90 days; that is separate from S3 Object Lock retention.

The initial successful run tested the original implementation; the later code-review revision explicitly propagates failed S3 upload commands and missing VersionIds out of command substitution, and adds the signing result to PR comments. The required final gate must pass on the updated PR before merge.

### Artifact inventory

| File | Purpose |
| --- | --- |
| [receipt.json](evidence/lab-4-4/receipt.json) | Vault, run and attempt, bundle key, SHA-256, bundle/hash/signature VersionIds and execution references |
| [receipt-version.txt](evidence/lab-4-4/receipt-version.txt) | S3 VersionId for the receipt itself |
| [verification.txt](evidence/lab-4-4/verification.txt) | Local positive-control verification output |
| [tamper-test.txt](evidence/lab-4-4/tamper-test.txt) | Expected integrity failure and confirmation of rejection |
| [grc-gate.yml](.github/workflows/grc-gate.yml) | CI integration, current-run evidence collection and final enforcement |
| [sign-evidence.sh](scripts/sign-evidence.sh) | Archive, digest, keyless signature, scoped S3 uploads and receipt |
| [verify-evidence.sh](scripts/verify-evidence.sh) | Read-only exact-version verification and local tamper test |

### Reproduction

Requires authorized AWS access to the four object versions and GitHub Actions artifact, AWS CLI v2, Bash, Python 3, Cosign 3.1.7 and `shasum`. Authenticate using the temporary AWS CLI profile `default`; the verifier uses region `us-east-2`. Use the actual run ID, attempt, PR number and verified receipt VersionId. For this execution, from the repository root:

```bash
RUN_ID=52174543876
VAULT=$(terraform -chdir=terraform/primitives/evidence-vault output -raw vault_name)
RECEIPT_VERSION=$(cat evidence/lab-4-4/receipt-version.txt)

bash scripts/verify-evidence.sh "$RUN_ID" 1 4 "$VAULT" "$RECEIPT_VERSION"
bash scripts/verify-evidence.sh "$RUN_ID" 1 4 "$VAULT" "$RECEIPT_VERSION" --tamper
```

The second command is expected to exit nonzero because the local bytes no longer match the signed archive. The first requires all four versions to remain retrievable and under active governance retention. Historical verification logs remain useful after retention expires, but a new preservation check will then fail, as intended.

### Control alignment (lab-specific)

| NIST SP 800-53 control | Implementation support |
| --- | --- |
| AU-9 — Protection of audit information | Access-restricted evidence vault, integrity checks, protected versions and exact-version receipts |
| AU-11 — Audit record retention | One-day default governance policy; independent active retention checks |
| SI-7 — Software, firmware, and information integrity | Cryptographic digest and signing, local negative tamper test |
| SC-13 — Cryptographic protection | SHA-256 and Cosign keyless signature verification |
| CM-3 — Configuration change control | Required pull-request gate and recorded run results |
| AC-3 — Access enforcement | Repository-constrained OIDC trust, scoped additional write authorization, bucket public access prevention |

These are control-objective mappings, not formal NIST control assessments. The course intends the signing step to run for policy-failing PRs when the required evidence is available. The workflow ordering implements that intent, but an independently signed negative CI run was not demonstrated in this lab; the negative test here addressed archive integrity. Certificate identity does not establish that the workflow itself or its runner is uncompromised. Object Lock protects retained versions; it does not prohibit every future version at the same key. Conditional creation and exact-version retrieval address that distinction. No attempted malicious S3 overwrite, signature-specific tampering after bypassing the hash check, or governance-retention bypass was tested in this lab.

### Operational handoff and cleanup

The vault, OIDC role and inline upload policy remain active for subsequent labs. The signing step is part of the required CI check, so removing those dependencies without modifying the workflow can block future merges. The one-day retention period does not automatically delete stored objects; storage/request charges may remain, and further PR runs create additional versions. After the course, arrange authorized cleanup of the relevant versions and coordinated decommissioning of the role/vault integration. Do not retain sensitive data or publish raw secret-bearing artifacts to this public repository. The receipt contains infrastructure identifiers but no authentication secrets; review any future evidence before publication.

Source: [GRC Engineering Club — Lab 4.4](https://github.com/GRCEngClub/cgep-labs/blob/main/guides/04_04_evidence_chain_of_custody.md). This is an educational implementation and not a certification award, production-grade assurance platform, or claim of full organizational compliance.
