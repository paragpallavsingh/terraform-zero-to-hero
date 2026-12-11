terraform {
  backend "s3" {
    # S3 backend bucket bootstrapped separately with aws s3api.
    bucket = "parag-terraform-state-093366266570"

    # Remote state path for this Day 4 configuration.
    key    = "day4/terraform.tfstate"
    region = "us-east-1"

    # Encrypt remote Terraform state.
    encrypt = true

    # S3-native state locking.
    use_lockfile = true
  }
}
