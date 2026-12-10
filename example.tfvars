# Copy to terraform.tfvars (gitignored) and change what you need.
# Terraform loads terraform.tfvars automatically.
aws_region         = "us-east-1"
project_name       = "tf-fundamentals"
environment        = "dev"
vpc_cidr           = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"
availability_zone  = "us-east-1a"
