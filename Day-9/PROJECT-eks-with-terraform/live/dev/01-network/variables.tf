variable "aws_region" {
  description = "AWS region where the Terraform EKS cluster will be created"
  type        = string
  default     = "us-east-1"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]+$", var.aws_region))
    error_message = "aws_region must be a valid AWS region, for example us-east-1."
  }
}
