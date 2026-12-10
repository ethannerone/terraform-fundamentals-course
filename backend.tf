# Remote state in S3. The bucket is created by bootstrap/ (lesson 4).
# Partial configuration, combined at init time:
#   backend.hcl            bucket and region (gitignored: account-specific)
#   envs/<env>.s3.tfbackend the state key, one per environment (lesson 11)
# terraform init -reconfigure -backend-config=backend.hcl -backend-config=envs/dev.s3.tfbackend
terraform {
  backend "s3" {
    encrypt      = true
    use_lockfile = true # S3 native locking (Terraform 1.10+); no DynamoDB table needed
  }
}
