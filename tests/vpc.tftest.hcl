# Unit tests for modules/vpc. The AWS provider is mocked: no credentials, no cost, ~1 second.

mock_provider "aws" {
  override_data {
    target = data.aws_availability_zones.available
    values = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }
}

variables {
  name_prefix = "test"
  cidr_block  = "10.0.0.0/16"
  public_subnets = {
    a = { cidr = "10.0.1.0/24", az = "us-east-1a" }
    b = { cidr = "10.0.2.0/24", az = "us-east-1b" }
  }
}

run "creates_one_subnet_per_entry" {
  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = length(aws_subnet.public) == 2
    error_message = "Expected one subnet per entry in public_subnets."
  }

  assert {
    condition     = aws_subnet.public["b"].cidr_block == "10.0.2.0/24" && aws_subnet.public["b"].availability_zone == "us-east-1b"
    error_message = "Subnet b did not get its CIDR and AZ from the input map."
  }

  assert {
    condition     = aws_subnet.public["a"].tags["Name"] == "test-public-a"
    error_message = "Subnet Name tag should be <name_prefix>-public-<key>."
  }
}

run "every_subnet_routes_to_the_internet" {
  module {
    source = "./modules/vpc"
  }

  assert {
    condition     = one(aws_route_table.public.route).gateway_id == aws_internet_gateway.this.id
    error_message = "The public route table must send 0.0.0.0/0 to the internet gateway."
  }

  assert {
    condition     = keys(aws_route_table_association.public) == keys(aws_subnet.public)
    error_message = "Every public subnet needs a route table association."
  }

  assert {
    condition     = keys(output.public_subnet_ids) == ["a", "b"]
    error_message = "public_subnet_ids must be keyed like the input map."
  }
}

run "rejects_an_unavailable_az" {
  command = plan

  module {
    source = "./modules/vpc"
  }

  variables {
    public_subnets = {
      a = { cidr = "10.0.1.0/24", az = "us-west-2a" }
    }
  }

  expect_failures = [aws_subnet.public]
}

run "rejects_an_invalid_cidr" {
  command = plan

  module {
    source = "./modules/vpc"
  }

  variables {
    cidr_block = "10.0.0.0/33"
  }

  expect_failures = [var.cidr_block]
}
