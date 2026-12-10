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
