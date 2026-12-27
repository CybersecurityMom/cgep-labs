# METADATA
# title: SC-28 - Encryption at Rest (GCS)
# description: "Every Google Cloud Storage bucket must have a customer-managed encryption key."
# custom:
#   control_id: SC-28
#   framework: nist-800-53
#   severity: high
#   remediation: "Add an encryption block referencing a customer-managed KMS key."

package compliance.sc28

import rego.v1

deny contains msg if {
	some resource in input.planned_values.root_module.resources
	resource.type == "google_storage_bucket"
	not has_cmek(resource)

	msg := sprintf(
		"[SC-28] %s: missing customer-managed encryption key.",
		[resource.address],
	)
}

deny contains msg if {
	some child in input.planned_values.root_module.child_modules
	some resource in child.resources
	resource.type == "google_storage_bucket"
	not has_cmek(resource)

	msg := sprintf(
		"[SC-28] %s: missing customer-managed encryption key.",
		[resource.address],
	)
}

has_cmek(resource) if {
	count(resource.values.encryption) > 0
	not empty_kms_key(resource.values.encryption[0])
}

empty_kms_key(enc) if enc.default_kms_key_name == ""
empty_kms_key(enc) if enc.default_kms_key_name == null
