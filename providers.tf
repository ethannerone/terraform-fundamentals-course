terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Credentials come from the AWS_PROFILE environment variable, never from this file.
provider "aws" {
  # Hardcoded on purpose for now. Lesson 3 turns this into a variable.
  region = "us-east-1"

  default_tags {
    tags = {
      ManagedBy = "terraform"
      Course    = "terraform-fundamentals"
    }
  }
}
