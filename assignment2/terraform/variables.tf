variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "ami_id" {
  type    = string
  default = "ami-0aacbf72109c53c0c"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "vpc_id" {
  type    = string
  default = "vpc-09f164c3e166e37e7"
}

variable "subnet_id" {
  type    = string
  default = "subnet-024ef07de6aa7cadc"
}

variable "instance_profile" {
  type    = string
  default = "LabInstanceProfile"
}

variable "golden_ami_id" {
  description = "Packer golden AMI for Assignment 2"
  type        = string
  default     = "ami-0805e834740f64366"
}
