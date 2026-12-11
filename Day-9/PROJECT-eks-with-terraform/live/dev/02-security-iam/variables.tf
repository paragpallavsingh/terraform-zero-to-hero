variable "aws_region" {
  description = "AWS region where IAM resources are managed"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Deployment environment name"
  type        = string
  default     = "dev"
}

variable "role_name_prefix" {
  description = "Approved IAM role prefix for the training account"
  type        = string
  default     = "platform-eks-tf"
}
