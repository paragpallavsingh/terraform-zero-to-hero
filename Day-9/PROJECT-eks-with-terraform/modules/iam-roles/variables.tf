variable "cluster_role_name" {
  description = "IAM role name used by the EKS control plane"
  type        = string
}

variable "node_role_name" {
  description = "IAM role name used by EKS worker nodes"
  type        = string
}

variable "tags" {
  description = "Common tags applied to IAM roles"
  type        = map(string)
  default     = {}
}
