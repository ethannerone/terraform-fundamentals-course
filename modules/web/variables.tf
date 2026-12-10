variable "name_prefix" {
  description = "Prefix for every Name tag, e.g. \"tf-fundamentals-dev\"."
  type        = string
}

variable "vpc_id" {
  description = "VPC to create the security group in."
  type        = string
}

variable "subnet_id" {
  description = "Public subnet to launch the instance in."
  type        = string
}

variable "ami_id" {
  description = "AMI for the instance. Must be Amazon Linux 2023 (the user data uses dnf)."
  type        = string

  validation {
    condition     = startswith(var.ami_id, "ami-")
    error_message = "ami_id must look like an AMI ID, e.g. ami-0123456789abcdef0."
  }
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}

variable "allowed_http_cidrs" {
  description = "IPv4 CIDR blocks allowed to reach the web server on port 80."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
