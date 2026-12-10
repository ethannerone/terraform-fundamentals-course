environment       = "prod"
vpc_cidr          = "10.1.0.0/16" # different from dev, so the two could be peered later
web_instance_type = "t3.small"

public_subnets = {
  a = { cidr = "10.1.1.0/24", az = "us-east-1a" }
  b = { cidr = "10.1.2.0/24", az = "us-east-1b" }
  c = { cidr = "10.1.3.0/24", az = "us-east-1c" }
}
