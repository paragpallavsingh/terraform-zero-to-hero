provider "aws" {
  region = "us-east-1"
}

module "ec2_instance" {
  source              = "./modules/ec2_instance"
  ami_value           = "ami-0face70456074a9dd"
  instance_type_value = "t2.micro"
  subnet_id_value     = "subnet-01d04f723f30fa09b"
}

output "ec2_public_ip" {
  description = "Public IP address returned by the EC2 child module"
  value       = module.ec2_instance.public_ip_address
}

