module "vpc" {
  source = "../../../modules/vpc"

  name                = "terraform-dev"
  cidr_block          = "10.30.0.0/16"
  availability_zones  = ["us-east-1a", "us-east-1b"]
  public_subnet_cidrs = ["10.30.1.0/24", "10.30.2.0/24"]

  tags = {
    Environment = "dev"
    ManagedBy   = "terraform"
    Project     = "eks-learning"
  }
}
