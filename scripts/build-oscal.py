#!/usr/bin/env python3
"""Build the Lab 6.1 OSCAL authoring models from the real pipeline receipt."""
import json
import re
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote
from uuid import uuid4

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / ".trestle-work"
EVIDENCE = ROOT / "evidence/lab-6-1"
RECEIPT = json.loads((EVIDENCE / "receipt.json").read_text())
RECEIPT_VERSION = (EVIDENCE / "receipt-version.txt").read_text().strip()
CATALOG = ("https://raw.githubusercontent.com/usnistgov/oscal-content/"
           "f0de6d8d8c059d374f15e0ae07508d82e370fc1d/"
           "nist.gov/SP800-53/rev5/json/NIST_SP-800-53_rev5_catalog.json")
OSCAL_VERSION = "1.2.1"
NS = "https://github.com/CybersecurityMom/cgep-labs"
# The course catalog URL on main moves. Pin the independently reviewed NIST source.
assert RECEIPT["run_id"] == "52180581837"
assert RECEIPT["workflow_ref"] == "CybersecurityMom/cgep-labs/.github/workflows/grc-gate.yml@refs/pull/6/merge"
assert re.fullmatch(r"[0-9a-f]{64}", RECEIPT["sha256"])
assert re.fullmatch(r"[0-9a-f]{40}", RECEIPT["commit"])
assert RECEIPT["bundle_key"] == (
    f"runs/{RECEIPT['run_id']}/attempt-{RECEIPT['run_attempt']}/"
    f"evidence-{RECEIPT['run_id']}-{RECEIPT['run_attempt']}-{RECEIPT['commit']}.tar.gz"
)
for version in (RECEIPT_VERSION, RECEIPT["version_id"], RECEIPT["hash_version_id"],
                RECEIPT["signature_version_id"]):
    assert version and version not in ("null", "None") and not any(c.isspace() for c in version)
assert re.fullmatch(r"[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]", RECEIPT["vault"])

# S3 URI points to the actual key; the query records the exact object version.
# The verifier uses receipt fields, not a shell interpretation of the URI.
bundle_uri = f"s3://{RECEIPT['vault']}/{quote(RECEIPT['bundle_key'], safe='/')}?versionId={quote(RECEIPT['version_id'], safe='')}"
receipt_key = f"runs/{RECEIPT['run_id']}/attempt-{RECEIPT['run_attempt']}/receipt.json"
receipt_uri = f"s3://{RECEIPT['vault']}/{receipt_key}?versionId={quote(RECEIPT_VERSION, safe='')}"
now = datetime.now(timezone.utc).isoformat()
uid = lambda: str(uuid4())

def metadata(title):
    return {"title": title, "last-modified": now, "version": "1.0.0",
            "oscal-version": OSCAL_VERSION}

def prop(name, value):
    return {"name": name, "ns": NS, "value": value}

controls = {
    "sc-28": (
        "Explicit default AES256 server-side encryption is configured for the primary and log buckets. "
        "This covers the at-rest encryption mechanism for this S3 pattern; it is not a claim that every object or enterprise key-management requirement was assessed.",
        ["aws_s3_bucket_server_side_encryption_configuration.primary",
         "aws_s3_bucket_server_side_encryption_configuration.log"]),
    "ac-3": (
        "All four public-access-block settings are explicitly true on both buckets. "
        "This implements the public-access restriction portion of access enforcement; it does not establish all IAM authorizations.",
        ["aws_s3_bucket_public_access_block.primary", "aws_s3_bucket_public_access_block.log"]),
    "au-3": (
        "Server access logging is configured on the primary bucket to a dedicated log bucket under access-logs/. "
        "This supports audit-record collection; the configuration alone does not verify delivery, completeness or all required audit-record fields.",
        ["aws_s3_bucket_logging.primary", "aws_s3_bucket.log", "aws_s3_bucket_acl.log"]),
    "cm-6": (
        "AWS provider default tags encode the lab's configuration metadata; object versioning is explicitly enabled on the primary bucket. "
        "These support the selected configuration-setting objectives, not an organization-wide configuration-management assessment.",
        ["provider.aws.default_tags", "aws_s3_bucket_versioning.primary"]),
}

requirements = []
for control_id, (description, resources) in controls.items():
    requirements.append({
        "uuid": uid(),
        "control-id": control_id,
        "description": description,
        "props": [
            {"name": "implementation-status", "value": "partial"},
            *[prop("terraform-resource", resource) for resource in resources],
            prop("evidence-object-version", RECEIPT["version_id"]),
            prop("evidence-sha256", RECEIPT["sha256"]),
        ],
        "links": [
            {"rel": "evidence", "href": bundle_uri,
             "text": "Version-specific signed CI bundle containing the Terraform plan and gate results."},
            {"rel": "evidence-receipt", "href": receipt_uri,
             "text": "Version-specific receipt identifying the bundle, hash and signature objects."},
        ],
    })

party = uid()
component_metadata = metadata("CGE-P compliant-s3 Terraform primitive v1")
component_metadata["roles"] = [{"id": "provider", "title": "Component provider"}]
component_metadata["parties"] = [{"uuid": party, "type": "person", "name": "Aqueelah Emanuel"}]
component = {"component-definition": {
    "uuid": uid(),
    "metadata": component_metadata,
    "components": [{
        "uuid": uid(), "type": "software", "title": "compliant-s3",
        "description": "Terraform pattern for a primary AWS S3 bucket and dedicated access-log bucket with encryption, public access prevention, versioning, logging and compliance metadata.",
        "purpose": "Demonstrate repeatable security configuration and traceable plan-time evidence in a controlled educational lab.",
        "responsible-roles": [{"role-id": "provider", "party-uuids": [party]}],
        "control-implementations": [{
            "uuid": uid(), "source": CATALOG,
            "description": "Selected portions of NIST SP 800-53 Rev. 5 controls supported by the Terraform primitive. These are implementation narratives with evidence links, not claims of full control satisfaction.",
            "implemented-requirements": requirements
        }]
    }]
}}
profile = {"profile": {
    "uuid": uid(),
    "metadata": metadata("CGE-P minimum control selection"),
    "imports": [{"href": CATALOG, "include-controls": [{"with-ids": list(controls)}]}],
    "merge": {"as-is": True},
}}

def write_model(path, model):
    if not path.is_file():
        raise SystemExit(f"Run trestle create first: {path}")
    path.write_text(json.dumps(model, indent=2) + "\n", encoding="utf-8")

write_model(WORK / "component-definitions/compliant-s3-v1/component-definition.json", component)
write_model(WORK / "profiles/cge-p-minimum/profile.json", profile)
print("PASS: Four control narratives and version-specific evidence URIs generated.")
print("PASS: Profile imports exactly SC-28, AC-3, AU-3 and CM-6.")
