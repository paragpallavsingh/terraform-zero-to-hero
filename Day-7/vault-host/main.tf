terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_key_pair" "vault" {
  key_name   = "parag-day7-vault-key"
  public_key = file(pathexpand("~/.ssh/id_rsa.pub"))
}

data "aws_subnet" "public" {
  id = var.subnet_id
}

resource "aws_security_group" "vault" {
  name   = "terraform-day7-vault-sg"
  vpc_id = data.aws_subnet.public.vpc_id

  ingress {
    description = "SSH from training VM"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "Vault from training VM"
    from_port   = 8200
    to_port     = 8200
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "terraform-day7-vault-sg"
  }
}

resource "aws_instance" "vault" {
  ami                         = var.ami_id
  instance_type               = "t2.micro"
  subnet_id                   = var.subnet_id
  key_name                    = aws_key_pair.vault.key_name
  vpc_security_group_ids      = [aws_security_group.vault.id]
  associate_public_ip_address = true

  tags = {
    Name = "terraform-day7-vault"
  }

  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = file(pathexpand(var.private_key_path))
    host        = self.public_ip
  }

  provisioner "remote-exec" {
    inline = [
      "sudo apt-get update -y",
      "sudo apt-get install -y gpg wget lsb-release curl",
      "wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg",
      "echo \"deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main\" | sudo tee /etc/apt/sources.list.d/hashicorp.list",
      "sudo apt-get update -y",
      "sudo apt-get install -y vault",
      "sudo mkdir -p /opt/vault",
      "sudo chown ubuntu:ubuntu /opt/vault",
      "sudo -u ubuntu sh -c 'nohup vault server -dev -dev-root-token-id=root -dev-listen-address=0.0.0.0:8200 > /opt/vault/vault.log 2>&1 < /dev/null &'",
      "sleep 8",
      "curl --fail http://127.0.0.1:8200/v1/sys/health",
      "echo Vault installation completed"
    ]
  }
}

output "vault_public_ip" {
  value = aws_instance.vault.public_ip
}

output "vault_address" {
  value = "http://${aws_instance.vault.public_ip}:8200"
}
