variable "aws_region" {
  description = "Region for the state bucket. Use the same region as the main configuration."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique name for the state bucket, e.g. \"yourname-tf-fundamentals-state\"."
  type        = string
}
