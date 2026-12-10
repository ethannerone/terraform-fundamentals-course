output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = module.vpc.vpc_cidr
}

output "public_subnet_ids" {
  description = "IDs of the public subnets, keyed like var.public_subnets."
  value       = module.vpc.public_subnet_ids
}

output "web_url" {
  description = "URL of the web server. Allow a minute after apply for nginx to install."
  value       = "http://${module.web.public_ip}"
}

output "deployed_to" {
  description = "AWS account and region this state manages. Check it before every apply."
  value       = "${data.aws_caller_identity.current.account_id} / ${data.aws_region.current.region}"
}

output "web_ami" {
  description = "AMI the web server was planned with."
  value       = "${data.aws_ami.al2023.name} (${data.aws_ami.al2023.id})"
}
