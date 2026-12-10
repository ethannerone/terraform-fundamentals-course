# Unit tests for modules/web, with the AWS provider mocked.

mock_provider "aws" {}

variables {
  name_prefix = "test"
  vpc_id      = "vpc-0123456789abcdef0"
  subnet_id   = "subnet-0123456789abcdef0"
  ami_id      = "ami-0123456789abcdef0"
}

run "web_server_defaults" {
  module {
    source = "./modules/web"
  }

  assert {
    condition     = aws_instance.this.instance_type == "t3.micro"
    error_message = "Default instance type should be t3.micro."
  }

  assert {
    condition     = aws_instance.this.metadata_options[0].http_tokens == "required"
    error_message = "The instance must require IMDSv2."
  }

  assert {
    condition     = alltrue([for rule in aws_vpc_security_group_ingress_rule.http : rule.from_port == 80 && rule.to_port == 80])
    error_message = "Only port 80 may be opened."
  }
}

run "one_ingress_rule_per_cidr" {
  module {
    source = "./modules/web"
  }

  variables {
    allowed_http_cidrs = ["198.51.100.0/24", "203.0.113.7/32"]
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.http) == 2
    error_message = "Expected one ingress rule per allowed CIDR."
  }
}

run "rejects_a_malformed_ami_id" {
  command = plan

  module {
    source = "./modules/web"
  }

  variables {
    ami_id = "0123456789abcdef0"
  }

  expect_failures = [var.ami_id]
}

run "fails_without_a_public_ip" {
  state_key = "no_public_ip" # fresh state: the earlier runs' instance would otherwise be reused

  module {
    source = "./modules/web"
  }

  override_resource {
    target = aws_instance.this
    values = {
      public_ip = ""
    }
  }

  expect_failures = [aws_instance.this]
}
