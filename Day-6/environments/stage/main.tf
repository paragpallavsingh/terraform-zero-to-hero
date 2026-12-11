terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "ec2_instance" {
  source        = "../../modules/ec2_instance"
  ami           = var.ami
  instance_type = "t2.medium"
}

variable "ami" {
  type        = string
  description = "AMI ID for the stage environment"
}
