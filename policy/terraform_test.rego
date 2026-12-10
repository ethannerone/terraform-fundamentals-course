# Unit tests for the policies. Run: conftest verify
package main

instance(after) := {"resource_changes": [{
	"address": "module.web.aws_instance.this",
	"type": "aws_instance",
	"change": {"actions": ["create"], "after": after},
}]}

ingress(after) := {"resource_changes": [{
	"address": "module.web.aws_vpc_security_group_ingress_rule.ssh",
	"type": "aws_vpc_security_group_ingress_rule",
	"change": {"actions": ["create"], "after": after},
}]}

good_instance := {
	"instance_type": "t3.micro",
	"metadata_options": [{"http_tokens": "required"}],
	"tags": {"Name": "web"},
}

test_good_instance_passes if {
	count(deny) == 0 with input as instance(good_instance)
}

test_imdsv1_denied if {
	some msg in deny with input as instance(object.union(good_instance, {"metadata_options": [{"http_tokens": "optional"}]}))
	contains(msg, "IMDSv2")
}

test_large_instance_denied if {
	some msg in deny with input as instance(object.union(good_instance, {"instance_type": "m7i.4xlarge"}))
	contains(msg, "not allowed")
}

test_missing_name_tag_denied if {
	some msg in deny with input as instance(object.union(object.remove(good_instance, ["tags"]), {"tags": {}}))
	contains(msg, "Name tag")
}

test_null_tags_denied if {
	some msg in deny with input as instance(object.union(good_instance, {"tags": null}))
	contains(msg, "Name tag")
}

test_ssh_from_internet_denied if {
	some msg in deny with input as ingress({"cidr_ipv4": "0.0.0.0/0", "ip_protocol": "tcp", "from_port": 22, "to_port": 22, "tags": {"Name": "ssh"}})
	contains(msg, "SSH/RDP")
}

test_all_traffic_from_internet_denied if {
	some msg in deny with input as ingress({"cidr_ipv4": "0.0.0.0/0", "ip_protocol": "-1", "tags": {"Name": "all"}})
	contains(msg, "SSH/RDP")
}

test_http_from_internet_allowed if {
	count(deny) == 0 with input as ingress({"cidr_ipv4": "0.0.0.0/0", "ip_protocol": "tcp", "from_port": 80, "to_port": 80, "tags": {"Name": "http"}})
}

test_ssh_from_narrow_cidr_allowed if {
	count(deny) == 0 with input as ingress({"cidr_ipv4": "203.0.113.7/32", "ip_protocol": "tcp", "from_port": 22, "to_port": 22, "tags": {"Name": "ssh"}})
}

test_deletes_are_ignored if {
	count(deny) == 0 with input as {"resource_changes": [{
		"address": "aws_instance.old",
		"type": "aws_instance",
		"change": {"actions": ["delete"], "after": null},
	}]}
}
