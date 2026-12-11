terraform {
  backend "s3" {
    # S3 backend bucket bootstrapped separately with aws s3api.
    bucket = "parag-terraform-state-093366266570"

    # Remote state path.
    key    = "day4/terraform.tfstate"
    region = "us-east-1"

    # Encrypt the remote Terraform state.
    encrypt = true

    # New S3-native lock file.
    use_lockfile = true

    # Legacy DynamoDB locking retained for migration and reference.
    dynamodb_table = "terraform-lock"
  }
}
