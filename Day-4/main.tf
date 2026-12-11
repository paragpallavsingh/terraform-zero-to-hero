provider "aws" {
  region = "us-east-1"
}

resource "aws_instance" "parag-day4" {
  instance_type = "t2.micro"
  ami           = "ami-0face70456074a9dd"
  subnet_id     = "subnet-01d04f723f30fa09b"

  tags = {
    Name = "terraform-day4-backend-test"
  }
}

resource "aws_s3_bucket" "s3_bucket" {
  bucket = "parag-day4-test-093366266570"
}

# Backend locking table bootstrapped separately with:
# aws s3api ...
# aws dynamodb create-table ...
#
# It is referenced by backend.tf but intentionally not managed here.
#
# resource "aws_dynamodb_table" "terraform_lock" {
#   name         = "terraform-lock"
#   billing_mode = "PAY_PER_REQUEST"
#   hash_key     = "LockID"
#
#   attribute {
#     name = "LockID"
#     type = "S"
#   }
# }
