#!/usr/bin/env bash
set -euo pipefail
umask 077

: "${VAULT:?Evidence vault required}"
: "${GITHUB_RUN_ID:?GitHub run ID required}"
: "${GITHUB_RUN_ATTEMPT:?Run attempt required}"
: "${GITHUB_SHA:?Commit SHA required}"
: "${GITHUB_WORKFLOW_REF:?Workflow identity required}"

ROOT=$(pwd -P)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/payload" "$ROOT/evidence/lab-4-4"

for file in plan.json plan.txt conftest-results.json tfsec.sarif run-status.txt; do
  test -s "$ROOT/evidence/lab-4-3/$file"
  cp "$ROOT/evidence/lab-4-3/$file" "$WORK/payload/"
done

cd "$WORK"

python3 - <<'PY' > payload/metadata.json
import os
import json

print(json.dumps({
    "run_id": os.environ["GITHUB_RUN_ID"],
    "run_attempt": os.environ["GITHUB_RUN_ATTEMPT"],
    "commit": os.environ["GITHUB_SHA"],
    "workflow_ref": os.environ["GITHUB_WORKFLOW_REF"]
}, indent=2))
PY

BUNDLE="evidence-${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}-${GITHUB_SHA}.tar.gz"
PREFIX="runs/${GITHUB_RUN_ID}/attempt-${GITHUB_RUN_ATTEMPT}"

tar -czf "$BUNDLE" -C payload .

sha256sum "$BUNDLE" | awk '{print $1}' > "${BUNDLE}.sha256"

cosign sign-blob --yes \
  --bundle "${BUNDLE}.sig.bundle" "$BUNDLE"

put_object() {
  local version

  version=$(aws s3api put-object \
    --bucket "$VAULT" \
    --key "$PREFIX/$1" \
    --body "$1" \
    --if-none-match '*' \
    --checksum-algorithm SHA256 \
    --query VersionId --output text) || return 1

  [[ -n "$version" && "$version" != "None" && "$version" != "null" ]] || {
    echo "FAIL: Missing S3 VersionId" >&2
    return 1
  }

  printf '%s\n' "$version"
}

VERSION_ID=$(put_object "$BUNDLE")
HASH_VERSION=$(put_object "${BUNDLE}.sha256")
SIG_VERSION=$(put_object "${BUNDLE}.sig.bundle")

python3 - "$VAULT" "$PREFIX" "$BUNDLE" "$VERSION_ID" "$HASH_VERSION" "$SIG_VERSION" <<'PY' > receipt.json
import sys
import json
import os
from pathlib import Path

vault, prefix, bundle, version, hash_version, sig_version = sys.argv[1:]

print(json.dumps({
    "run_id": os.environ["GITHUB_RUN_ID"],
    "run_attempt": os.environ["GITHUB_RUN_ATTEMPT"],
    "vault": vault,
    "bundle_key": f"{prefix}/{bundle}",
    "version_id": version,
    "sha256": Path(bundle + ".sha256").read_text().strip(),
    "hash_version_id": hash_version,
    "signature_version_id": sig_version,
    "commit": os.environ["GITHUB_SHA"],
    "workflow_ref": os.environ["GITHUB_WORKFLOW_REF"]
}, indent=2))
PY

RECEIPT_VERSION=$(put_object receipt.json)

cp receipt.json "$ROOT/evidence/lab-4-4/receipt.json"
printf '%s\n' "$RECEIPT_VERSION" > "$ROOT/evidence/lab-4-4/receipt-version.txt"

echo "PASS: Signed evidence uploaded."
