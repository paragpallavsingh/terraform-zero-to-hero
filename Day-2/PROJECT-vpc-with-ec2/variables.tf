variable "cidr" {
  default = "10.0.0.0/16"
}
variable "ami_id" {
  description = "AMI ID for the EC2 instance"
  type        = string
}

