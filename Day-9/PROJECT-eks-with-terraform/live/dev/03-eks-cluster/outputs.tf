output "cluster_name" {
  description = "Terraform-managed EKS cluster name"
  value       = module.eks.cluster_name
}

output "cluster_arn" {
  description = "Terraform-managed EKS cluster ARN"
  value       = module.eks.cluster_arn
}

output "cluster_endpoint" {
  description = "Terraform-managed EKS API endpoint"
  value       = module.eks.cluster_endpoint
}

output "node_group_name" {
  description = "Terraform-managed EKS node group name"
  value       = module.eks.node_group_name
}

output "network_vpc_id" {
  description = "VPC ID consumed from the network stack"
  value       = data.terraform_remote_state.network.outputs.vpc_id
}

output "subnet_ids" {
  description = "Subnet IDs consumed from the network stack"
  value       = data.terraform_remote_state.network.outputs.public_subnet_ids
}
