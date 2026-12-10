# Organisation rules checked against `terraform show -json` plan output with conftest.
# Run: terraform show -json tfplan > plan.json && conftest test plan.json
package main

# Resources this plan creates or updates (deletes can't break these rules).
changes contains rc if {
	some rc in input.resource_changes
	some action in rc.change.actions
	action in {"create", "update"}
}

# 1. No SSH or RDP open to the whole internet.
deny contains msg if {
	some rc in changes
	rc.type == "aws_vpc_security_group_ingress_rule"
	rc.change.after.cidr_ipv4 == "0.0.0.0/0"
	opens_admin_port(rc.change.after)
	msg := sprintf("%s: SSH/RDP must not be open to 0.0.0.0/0. Use SSM Session Manager or a narrow CIDR.", [rc.address])
}

opens_admin_port(rule) if rule.ip_protocol == "-1"

opens_admin_port(rule) if {
	rule.ip_protocol == "tcp"
	some port in {22, 3389}
	rule.from_port <= port
	port <= rule.to_port
}

# 2. Instances must require IMDSv2.
deny contains msg if {
	some rc in changes
	rc.type == "aws_instance"
	not imdsv2_required(rc.change.after)
	msg := sprintf("%s: set metadata_options { http_tokens = \"required\" } (IMDSv2).", [rc.address])
}

imdsv2_required(after) if after.metadata_options[0].http_tokens == "required"

# 3. Only small, cheap instance types in this sandbox.
allowed_instance_types := {"t3.micro", "t3.small", "t4g.micro", "t4g.small"}

deny contains msg if {
	some rc in changes
	rc.type == "aws_instance"
	not rc.change.after.instance_type in allowed_instance_types
	msg := sprintf("%s: instance type %s is not allowed. Allowed: %v.", [rc.address, rc.change.after.instance_type, allowed_instance_types])
}

# 4. Every taggable resource needs a Name tag (the course convention).
deny contains msg if {
	some rc in changes
	"tags" in object.keys(rc.change.after)
	not has_name_tag(rc.change.after)
	msg := sprintf("%s: missing a Name tag.", [rc.address])
}

has_name_tag(after) if after.tags.Name != ""
