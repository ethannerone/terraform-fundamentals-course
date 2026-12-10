# Copy to terraform.tfvars (gitignored) and change what you need.
# Terraform loads terraform.tfvars automatically.
aws_region   = "us-east-1"
project_name = "tf-fundamentals"
environment  = "dev"
vpc_cidr     = "10.0.0.0/16"

public_subnets = {
  a = { cidr = "10.0.1.0/24", az = "us-east-1a" }
  b = { cidr = "10.0.2.0/24", az = "us-east-1b" }
}

web_instance_type = "t3.micro"
