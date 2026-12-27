#!/usr/bin/env bash

set -euo pipefail

POLICY_DIR="policies"
WORKSPACE=""
EVIDENCE_DIR="evidence/lab-3-4"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --workspace) WORKSPACE="$2"; shift 2 ;;
    --policy) POLICY_DIR="$2"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [[ -z "$WORKSPACE" || ! -f "$WORKSPACE/tfplan" ]]; then
  echo "Gate failed: saved Terraform plan required." >&2
  exit 2
fi

mkdir -p "$EVIDENCE_DIR"

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

rm -f "$EVIDENCE_DIR/conftest-results.json"

terraform -chdir="$WORKSPACE" show -json tfplan > "$WORK/plan.json"

# Reject unsupported inputs rather than reporting a misleading pass.
python3 - "$WORK/plan.json" <<'PY'
import json
import sys

with open(sys.argv[1]) as file:
    plan = json.load(file)

if plan.get("errored"):
    raise SystemExit("Gate failed: Terraform plan contains errors.")

configuration = plan["configuration"]["root_module"]
planned = plan["planned_values"]["root_module"]

if configuration.get("module_calls") or planned.get("child_modules"):
    raise SystemExit("Gate failed: nested modules require additional policy coverage.")

configured_buckets = {
    r["address"]
    for r in configuration["resources"]
    if r["type"] == "aws_s3_bucket"
}

planned_buckets = {
    r["address"]
    for r in planned["resources"]
    if r["type"] == "aws_s3_bucket"
}

if not configured_buckets or configured_buckets != planned_buckets:
    raise SystemExit("Gate failed: expected matching root-level AWS S3 buckets.")

print(f"Coverage check: {len(planned_buckets)} AWS S3 buckets.")
PY

cp "$WORK/plan.json" "$WORKSPACE/plan.json"

EXIT=0

for ns in compliance.sc28_aws compliance.ac3_aws compliance.cm6_aws; do
  if conftest test \
    --policy "$POLICY_DIR" \
    --namespace "$ns" \
    --output=json \
    "$WORKSPACE/plan.json" > "$WORK/$ns.json"
  then
    echo "$ns: PASS"
  else
    echo "$ns: FAIL"
    EXIT=1
  fi
done

python3 - "$WORK" <<'PY' > "$WORK/results.json"
import json
import sys
from pathlib import Path

directory = Path(sys.argv[1])
results = []

for namespace in (
    "compliance.sc28_aws",
    "compliance.ac3_aws",
    "compliance.cm6_aws"
):
    data = json.loads((directory / f"{namespace}.json").read_text())

    if not isinstance(data, list) or not data:
        raise SystemExit(f"Gate failed: invalid or empty result for {namespace}")

    if not all(item.get("namespace") == namespace for item in data):
        raise SystemExit(f"Gate failed: unexpected namespace for {namespace}")

    results.append(data)

print(json.dumps(results, indent=2))
PY

mv "$WORK/results.json" "$EVIDENCE_DIR/conftest-results.json"

if [[ "$EXIT" -eq 0 ]]; then
  echo "policy-gate: PASS"
else
  echo "policy-gate: FAIL"
fi

exit "$EXIT"
