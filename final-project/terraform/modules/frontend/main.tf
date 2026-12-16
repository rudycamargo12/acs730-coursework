terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

locals {
  name = "acs730-final-${var.environment}"

  common_tags = {
    Project     = "acs730-final-project"
    Environment = var.environment
    ManagedBy   = "Terraform"
    Role        = "frontend"
  }
}

resource "aws_security_group" "frontend" {
  name        = "${local.name}-frontend"
  description = "Restricted frontend network access"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP from deployment workstation"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["${var.workstation_private_ip}/32"]
  }

  # HTTPS access is required for SSM and package repositories.
  # Residual risk: outbound HTTPS can reach external destinations.
  # Author: Rudy Ernesto Camargo Penaranda
  # Date: 2026-12-15
  #tfsec:ignore:aws-ec2-no-public-egress-sgr
  egress {
    description = "HTTPS for SSM and package repositories"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Private Kubernetes backend access"
    from_port   = var.backend_port
    to_port     = var.backend_port
    protocol    = "tcp"
    cidr_blocks = ["${var.workstation_private_ip}/32"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.name}-frontend-sg"
  })
}

resource "aws_instance" "frontend" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.frontend.id]
  iam_instance_profile        = var.instance_profile
  associate_public_ip_address = true

  monitoring = false

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    encrypted             = true
    delete_on_termination = true
  }

  tags = merge(local.common_tags, {
    Name = "${local.name}-frontend"
  })

  volume_tags = local.common_tags
}
