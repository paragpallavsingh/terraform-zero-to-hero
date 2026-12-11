variable "aws_region" {
  description = "AWS region where the EKS cluster is created"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "Name of the Terraform-managed EKS cluster"
  type        = string
  default     = "terraform-dev-eks"
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.36"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}
