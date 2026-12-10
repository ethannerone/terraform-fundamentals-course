environment       = "dev"
vpc_cidr          = "10.0.0.0/16"
web_instance_type = "t3.micro"

public_subnets = {
  a = { cidr = "10.0.1.0/24", az = "us-east-1a" }
  b = { cidr = "10.0.2.0/24", az = "us-east-1b" }
}
