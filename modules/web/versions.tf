# Modules declare the providers they need but never configure them:
# the root module owns provider settings (region, credentials, default tags).
terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}
