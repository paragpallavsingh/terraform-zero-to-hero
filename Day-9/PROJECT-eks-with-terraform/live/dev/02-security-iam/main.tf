module "iam_roles" {
  source = "../../../modules/iam-roles"

  cluster_role_name = "${var.role_name_prefix}-${var.environment}-cluster-role"
  node_role_name    = "${var.role_name_prefix}-${var.environment}-node-role"

  tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "eks-learning"
  }
}
