terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "lab8" {
  name        = "lab8-security-group"
  description = "Lab 8 security policy demonstration"

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Outbound access"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "lab8-security-group"
  }
}

resource "aws_ebs_volume" "lab8" {
  availability_zone = "us-east-1a"
  size              = 8
  type              = "gp3"
  encrypted         = false

  tags = {
    Name = "lab8-volume"
  }
}
