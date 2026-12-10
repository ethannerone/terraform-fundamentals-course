variable "aws_region" {
  description = "Region for the state bucket. Use the same region as the main configuration."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique name for the state bucket, e.g. \"yourname-tf-fundamentals-state\"."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository allowed to deploy, as \"owner/name\". Leave null to skip creating the CI role."
  type        = string
  default     = null

  validation {
    condition     = var.github_repository == null || can(regex("^[\\w.-]+/[\\w.-]+$", var.github_repository))
    error_message = "github_repository must look like \"owner/name\"."
  }
}
