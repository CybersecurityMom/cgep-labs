#!/usr/bin/env bash

set -euo pipefail
umask 077

PROFILE="default"
WORKSPACE=""
RUN_ID=""
VAULT=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace) WORKSPACE="$2"; shift 2 ;;
    --run-id) RUN_ID="$2"; shift 2 ;;
    --vault) VAULT="$2"; shift 2 ;;
    --profile) PROFILE="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$WORKSPACE" || -z "$RUN_ID" || -z "$VAULT" ]]; then
  echo "Missing required arguments." >&2
  exit 2
fi

if [[ ! "$RUN_ID" =~ ^[a-zA-Z0-9_-]+$ ]]; then
  echo "Invalid run ID." >&2
  exit 2
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

CAPTURED_AT=$(date -u +%Y-%m-%dT%H:%M:%SZ)
BUNDLE_DIR="$WORK/bundle-$RUN_ID"

mkdir -p "$BUNDLE_DIR"

terraform -chdir="$WORKSPACE" show -json tfplan > "$BUNDLE_DIR/plan.json"
terraform -chdir="$WORKSPACE" state pull > "$BUNDLE_DIR/state.json"
git -C "$WORKSPACE" log -1 --pretty=full > "$BUNDLE_DIR/commit.txt"
terraform version > "$BUNDLE_DIR/version.txt"

python3 - "$BUNDLE_DIR" "$CAPTURED_AT" <<'PY'
import hashlib
import json
import sys
from pathlib import Path

directory = Path(sys.argv[1])
captured_at = sys.argv[2]

for name in ("plan.json", "state.json"):
    with (directory / name).open() as file:
        json.load(file)

manifest = []

for file in sorted(directory.iterdir()):
    data = file.read_bytes()
    if not data:
        raise SystemExit(f"Empty evidence file: {file.name}")
    manifest.append({
        "filename": file.name,
        "sha256": hashlib.sha256(data).hexdigest(),
        "size": len(data),
        "captured_at_utc": captured_at
    })

(directory / "manifest.json").write_text(
    json.dumps(manifest, indent=2) + "\n"
)
PY

BUNDLE_TGZ="$WORK/bundle-$RUN_ID.tar.gz"

tar -czf "$BUNDLE_TGZ" -C "$WORK" "bundle-$RUN_ID"

KEY="runs/$RUN_ID/bundle.tar.gz"

VERSION_ID=$(aws s3api put-object \
  --bucket "$VAULT" \
  --key "$KEY" \
  --body "$BUNDLE_TGZ" \
  --checksum-algorithm SHA256 \
  --profile "$PROFILE" \
  --region "${AWS_REGION:-us-east-2}" \
  --query VersionId \
  --output text)

if [[ -z "$VERSION_ID" || "$VERSION_ID" == "None" || "$VERSION_ID" == "null" ]]; then
  echo "Upload did not return a valid VersionId." >&2
  exit 1
fi

python3 - "$RUN_ID" "$VAULT" "$KEY" "$VERSION_ID" "$CAPTURED_AT" <<'PY'
import json
import sys

print(json.dumps(dict(zip(
    ["run_id", "vault", "key", "version_id", "captured_at_utc"],
    sys.argv[1:]
))))
PY
