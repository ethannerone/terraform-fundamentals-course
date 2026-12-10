output "state_bucket_name" {
  description = "Put this in backend.hcl as `bucket`."
  value       = aws_s3_bucket.state.bucket
}
