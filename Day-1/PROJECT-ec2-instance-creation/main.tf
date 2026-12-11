provider "aws" {
  region = "us-east-1" # Set your desired AWS region
}

resource "aws_instance" "example-ec2" {
  ami           = "ami-0face70456074a9dd" # Specify an appropriate AMI ID
  instance_type = "t2.micro"

  tags = {
    Name = "terraform-day1-instance"
  }
}
