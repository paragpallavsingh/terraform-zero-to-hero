output "cluster_role_name" {
  description = "Name of the Terraform-managed EKS cluster role"
  value       = module.iam_roles.cluster_role_name
}

output "cluster_role_arn" {
  description = "ARN of the Terraform-managed EKS cluster role"
  value       = module.iam_roles.cluster_role_arn
}

output "node_role_name" {
  description = "Name of the Terraform-managed EKS node role"
  value       = module.iam_roles.node_role_name
}

output "node_role_arn" {
  description = "ARN of the Terraform-managed EKS node role"
  value       = module.iam_roles.node_role_arn
}
