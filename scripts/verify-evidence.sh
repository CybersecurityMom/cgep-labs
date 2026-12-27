#!/usr/bin/env bash
set -euo pipefail
umask 077

RUN_ID="${1:?Run ID required}"
ATTEMPT="${2:?Run attempt required}"
PR="${3:?Pull request number required}"
VAULT="${4:?Vault name required}"
RECEIPT_VERSION="${5:?Receipt version required}"
MODE="${6:-verify}"

[[ "$RUN_ID" =~ ^[0-9]+$ ]]
[[ "$ATTEMPT" =~ ^[0-9]+$ ]]
[[ "$PR" =~ ^[0-9]+$ ]]

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

PREFIX="runs/${RUN_ID}/attempt-${ATTEMPT}"
WORKFLOW="CybersecurityMom/cgep-labs/.github/workflows/grc-gate.yml@refs/pull/${PR}/merge"

AWS=(aws --profile default --region us-east-2 --no-cli-pager)

download() {
  "${AWS[@]}" s3api get-object \
    --bucket "$VAULT" \
    --key "$1" \
    --version-id "$2" \
    "$3" >/dev/null
}

download "$PREFIX/receipt.json" "$RECEIPT_VERSION" receipt.json

python3 - "$VAULT" "$RUN_ID" "$ATTEMPT" "$WORKFLOW" "$PREFIX" <<'PY' > fields.txt
import json
import sys
import re

vault, run, attempt, workflow, prefix = sys.argv[1:]
r = json.load(open("receipt.json"))

expected = {
    "vault": vault,
    "run_id": run,
    "run_attempt": attempt,
    "workflow_ref": workflow
}

for k, v in expected.items():
    if r[k] != v:
        raise SystemExit(f"FAIL: Receipt {k} mismatch")

commit = r["commit"]
if not re.fullmatch(r"[0-9a-f]{40}", commit):
    raise SystemExit("FAIL: Invalid commit")

key = f"{prefix}/evidence-{run}-{attempt}-{commit}.tar.gz"

if r["bundle_key"] != key:
    raise SystemExit("FAIL: Unexpected bundle key")

if not re.fullmatch(r"[0-9a-f]{64}", r["sha256"]):
    raise SystemExit("FAIL: Invalid SHA-256")

fields = [
    key,
    r["version_id"],
    r["hash_version_id"],
    r["signature_version_id"],
    r["sha256"]
]

for field in fields:
    if not field or field in ("None", "null") or any(c.isspace() for c in field):
        raise SystemExit("FAIL: Invalid receipt field")

print("\t".join(fields))
PY

IFS=$'\t' read -r KEY VERSION HASH_VERSION SIG_VERSION EXPECTED_HASH < fields.txt

download "$KEY" "$VERSION" bundle.tar.gz
download "$KEY.sha256" "$HASH_VERSION" bundle.sha256
download "$KEY.sig.bundle" "$SIG_VERSION" bundle.sig.bundle

if [[ "$MODE" == "--tamper" ]]; then
  printf 'tampered' >> bundle.tar.gz
fi

ACTUAL_HASH=$(shasum -a 256 bundle.tar.gz | awk '{print $1}')

if [[ "$ACTUAL_HASH" != "$EXPECTED_HASH" || "$ACTUAL_HASH" != "$(cat bundle.sha256)" ]]; then
  echo "FAIL: SHA-256 mismatch"
  exit 1
fi

echo "PASS: SHA-256 integrity verified."

cosign verify-blob \
  --bundle bundle.sig.bundle \
  --certificate-identity "https://github.com/$WORKFLOW" \
  --certificate-oidc-issuer "https://token.actions.githubusercontent.com" \
  bundle.tar.gz

echo "PASS: Keyless signature and workflow identity verified."

python3 - <<'PY'
import json
import tarfile

receipt = json.load(open("receipt.json"))

with tarfile.open("bundle.tar.gz", "r:gz") as archive:
    metadata = json.load(archive.extractfile("./metadata.json"))

for key in ("run_id", "run_attempt", "commit", "workflow_ref"):
    if metadata[key] != receipt[key]:
        raise SystemExit(f"FAIL: Signed metadata mismatch: {key}")

print("PASS: Signed execution metadata verified.")
PY

check_retention() {
  "${AWS[@]}" s3api get-object-retention \
    --bucket "$VAULT" \
    --key "$1" \
    --version-id "$2" \
    --output json > retention.json

  python3 - <<'PY'
import json
from datetime import datetime, timezone

r = json.load(open("retention.json"))["Retention"]
expires = datetime.fromisoformat(r["RetainUntilDate"].replace("Z", "+00:00"))

if r["Mode"] != "GOVERNANCE" or expires <= datetime.now(timezone.utc):
    raise SystemExit("FAIL: Active governance retention not verified")
PY
}

check_retention "$KEY" "$VERSION"
check_retention "$KEY.sha256" "$HASH_VERSION"
check_retention "$KEY.sig.bundle" "$SIG_VERSION"
check_retention "$PREFIX/receipt.json" "$RECEIPT_VERSION"

echo "PASS: All four object versions have active governance retention."
echo "CHAIN INTACT"
