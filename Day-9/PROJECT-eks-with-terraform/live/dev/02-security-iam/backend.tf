terraform {
  backend "s3" {
    bucket       = "parag-terraform-state-093366266570"
    key          = "day9/dev/02-security-iam/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
