output "state_bucket_name" {
  description = "Put this in backend.hcl as `bucket`."
  value       = aws_s3_bucket.state.bucket
}

output "github_actions_role_arn" {
  description = "Set as the AWS_ROLE_ARN repository variable in GitHub."
  value       = one(aws_iam_role.github_actions[*].arn)
}

output "github_drift_role_arn" {
  description = "Set as the AWS_DRIFT_ROLE_ARN repository variable in GitHub."
  value       = one(aws_iam_role.github_drift[*].arn)
}
