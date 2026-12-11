data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket       = "parag-terraform-state-093366266570"
    key          = "day9/dev/01-network/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}

data "terraform_remote_state" "iam" {
  backend = "s3"

  config = {
    bucket       = "parag-terraform-state-093366266570"
    key          = "day9/dev/02-security-iam/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
  }
}

module "eks" {
  source = "../../../modules/eks"

  cluster_name       = var.cluster_name
  kubernetes_version = var.kubernetes_version
  subnet_ids         = data.terraform_remote_state.network.outputs.public_subnet_ids
  cluster_role_arn   = data.terraform_remote_state.iam.outputs.cluster_role_arn
  node_role_arn      = data.terraform_remote_state.iam.outputs.node_role_arn

  tags = {
    Environment = var.environment
    ManagedBy   = "terraform"
    Project     = "eks-learning"
  }
}
