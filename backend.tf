# Remote state in S3. The bucket is created by bootstrap/ (see lesson 4).
# Partial configuration: bucket and region come from backend.hcl, so no account-specific
# name is committed. Run: terraform init -backend-config=backend.hcl
terraform {
  backend "s3" {
    key          = "terraform-fundamentals/terraform.tfstate"
    encrypt      = true
    use_lockfile = true # S3 native locking (Terraform 1.10+); no DynamoDB table needed
  }
}
