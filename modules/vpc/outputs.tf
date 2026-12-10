output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs of the public subnets, keyed like var.public_subnets. Read through the route table associations, so anything using an ID waits until that subnet can reach the internet."
  value       = { for key, assoc in aws_route_table_association.public : key => assoc.subnet_id }
}

output "internet_gateway_id" {
  description = "ID of the internet gateway. Useful for depends_on when instances need internet at boot."
  value       = aws_internet_gateway.this.id
}
