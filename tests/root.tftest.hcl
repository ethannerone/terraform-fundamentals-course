# Tests for the root configuration: wiring between modules, naming, and input validation.
# Data sources are overridden so the plan is deterministic and needs no AWS account.

mock_provider "aws" {
  override_data {
    target = module.vpc.data.aws_availability_zones.available
    values = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }

  override_data {
    target = data.aws_ami.al2023
    values = {
      id            = "ami-0123456789abcdef0"
      name          = "al2023-ami-2023.0.0-kernel-6.1-x86_64"
      creation_date = "2099-01-01T00:00:00.000Z" # far future, so the ami_is_recent check passes
    }
  }

  override_data {
    target = data.aws_caller_identity.current
    values = {
      account_id = "111111111111"
    }
  }

  override_data {
    target = data.aws_region.current
    values = {
      region = "us-east-1"
    }
  }
}

run "wires_the_modules_together" {
  assert {
    condition     = module.web.instance_id != "" && output.web_url == "http://${module.web.public_ip}"
    error_message = "web_url should point at the web server's public IP."
  }

  assert {
    condition     = output.deployed_to == "111111111111 / us-east-1"
    error_message = "deployed_to should show the account and region."
  }

  assert {
    condition     = output.web_ami == "al2023-ami-2023.0.0-kernel-6.1-x86_64 (ami-0123456789abcdef0)"
    error_message = "The web server should use the AMI from the data source."
  }
}

run "names_include_project_and_environment" {
  command = plan

  variables {
    project_name = "shop"
    environment  = "staging"
  }

  assert {
    condition     = local.name_prefix == "shop-staging"
    error_message = "name_prefix should be <project_name>-<environment>."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}

run "rejects_a_bad_project_name" {
  command = plan

  variables {
    project_name = "Has Spaces"
  }

  expect_failures = [var.project_name]
}

run "warns_about_an_old_ami" {
  command = plan

  override_data {
    target = data.aws_ami.al2023
    values = {
      id            = "ami-0123456789abcdef0"
      name          = "al2023-ami-2023.0.0-kernel-6.1-x86_64"
      creation_date = "2020-01-01T00:00:00.000Z"
    }
  }

  expect_failures = [check.ami_is_recent]
}
