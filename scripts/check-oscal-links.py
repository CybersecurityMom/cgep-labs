#!/usr/bin/env python3
"""Cross-check authored OSCAL links, resolved controls and their evidence receipt."""
import hashlib
import json
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / ".trestle-work"
EVIDENCE = ROOT / "evidence/lab-6-1"
expected = {"sc-28", "ac-3", "au-3", "cm-6"}
component = json.loads((WORK / "component-definitions/compliant-s3-v1/component-definition.json").read_text())["component-definition"]
profile = json.loads((WORK / "profiles/cge-p-minimum/profile.json").read_text())["profile"]
catalog_path = WORK / "catalogs/cge-p-minimum-resolved/catalog.json"
catalog = json.loads(catalog_path.read_text())["catalog"]
receipt = json.loads((EVIDENCE / "receipt.json").read_text())
receipt_version = (EVIDENCE / "receipt-version.txt").read_text().strip()

ci = component["components"][0]["control-implementations"][0]
reqs = ci["implemented-requirements"]
assert len(reqs) == len(expected)
assert {r["control-id"] for r in reqs} == expected
assert len(profile["imports"]) == 1
source = profile["imports"][0]
assert source["href"] == ci["source"]
assert {i for s in source["include-controls"] for i in s["with-ids"]} == expected

def control_ids(node):
    for control in node.get("controls", []):
        yield control["id"]
        yield from control_ids(control)
    for group in node.get("groups", []):
        yield from control_ids(group)

ids = set(control_ids(catalog))
assert ids == expected, f"Unexpected resolved controls: {sorted(ids)}"
print("PASS: Resolved catalog contains exactly", ", ".join(sorted(ids)))

def assert_link(uri, key, version):
    link = urlsplit(uri)
    assert link.scheme == "s3" and link.netloc == receipt["vault"]
    assert unquote(link.path.lstrip("/")) == key
    assert parse_qs(link.query) == {"versionId": [version]}

receipt_key = f"runs/{receipt['run_id']}/attempt-{receipt['run_attempt']}/receipt.json"
for req in reqs:
    links = {link["rel"]: link["href"] for link in req["links"]}
    assert_link(links["evidence"], receipt["bundle_key"], receipt["version_id"])
    assert_link(links["evidence-receipt"], receipt_key, receipt_version)
    props = {p["name"]: p["value"] for p in req["props"]}
    assert props["evidence-object-version"] == receipt["version_id"]
    assert props["evidence-sha256"] == receipt["sha256"]
    print(f"PASS: {req['control-id']} evidence and receipt match exact versions")

assert (EVIDENCE / "chain-verification.txt").read_text().strip().endswith("CHAIN INTACT")
summary = {
    "profile_source": source["href"],
    "resolved_catalog_oscal_version": catalog["metadata"]["oscal-version"],
    "resolved_control_ids": sorted(ids),
    "resolved_catalog_sha256": hashlib.sha256(catalog_path.read_bytes()).hexdigest(),
    "linked_run_id": receipt["run_id"],
    "result": "PASS",
}
(EVIDENCE / "resolution.json").write_text(json.dumps(summary, indent=2) + "\n")
print("PASS: OSCAL links match the receipt used by the recorded successful chain verification.")
