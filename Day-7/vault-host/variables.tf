variable "ami_id" {
  type    = string
  default = "ami-073377883967f9a10"
}

variable "subnet_id" {
  type    = string
  default = "subnet-01d04f723f30fa09b"
}

variable "private_key_path" {
  type    = string
  default = "~/.ssh/id_rsa"
}

variable "admin_cidr" {
  description = "Public IP CIDR allowed to access SSH and Vault"
  type        = string
}
