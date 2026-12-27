# METADATA
# title: CM-6 - Configuration Settings (AWS)
# description: "Supported AWS resources must contain four required compliance tags."
# custom:
#   control_id: CM-6
#   framework: nist-800-53
#   severity: medium
#   remediation: "Add missing tags directly or through provider default_tags."

package compliance.cm6_aws

import rego.v1

required := {
	"Project",
	"Environment",
	"ManagedBy",
	"ComplianceScope",
}

labelable_type(t) if t == "aws_s3_bucket"
labelable_type(t) if t == "aws_dynamodb_table"
labelable_type(t) if t == "aws_lambda_function"
labelable_type(t) if t == "aws_kms_key"
labelable_type(t) if t == "aws_cloudtrail"

deny contains msg if {
	resource := all_resources[_]
	labelable_type(resource.type)

	provided := tag_keys(resource)
	missing := required - provided

	count(missing) > 0

	msg := sprintf(
		"[CM-6] %s: missing required tags %v.",
		[resource.address, sort(missing)],
	)
}

all_resources contains r if {
	some r in input.planned_values.root_module.resources
}

all_resources contains r if {
	some child in input.planned_values.root_module.child_modules
	some r in child.resources
}

tag_keys(resource) := keys if {
	resource.values.tags_all
	keys := {k | resource.values.tags_all[k]}
}

tag_keys(resource) := keys if {
	not resource.values.tags_all
	resource.values.tags
	keys := {k | resource.values.tags[k]}
}

tag_keys(resource) := set() if {
	not resource.values.tags_all
	not resource.values.tags
}
