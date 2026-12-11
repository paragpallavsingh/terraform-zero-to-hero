terraform {
  backend "s3" {
    # Backend bucket bootstrapped separately with aws s3api.
    bucket = "parag-terraform-state-093366266570"

    # Remote state path for this Day 4 configuration.
    key     = "day4/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true

    # DynamoDB lock table bootstrapped separately with aws dynamodb.
    dynamodb_table = "terraform-lock"
  }
}
