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
    description = "SSH access from a single documentation IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["203.0.113.10/32"]
  }

  # Justification: HTTPS egress is required for package repositories
  # and external APIs with changing public IP addresses.
  # Scope: TCP port 443 only. Residual exfiltration risk is accepted
  # for this static lab demonstration.
  # Author: Rudy Ernesto Camargo Penaranda
  # Date: 2026-12-14
  #tfsec:ignore:aws-ec2-no-public-egress-sgr
  egress {
    description = "Outbound HTTPS access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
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
  encrypted         = true

  tags = {
    Name = "lab8-volume"
  }
}
