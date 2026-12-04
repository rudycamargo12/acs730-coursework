packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = ">= 1.3.0"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "source_ami" {
  type    = string
  default = "ami-0aacbf72109c53c0c"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

source "amazon-ebs" "assignment2_web" {
  region        = var.aws_region
  source_ami    = var.source_ami
  instance_type = var.instance_type
  ssh_username  = "ec2-user"

  ssh_interface = "session_manager"

  iam_instance_profile = "LabInstanceProfile"

  ami_name = "acs730-assignment2-golden-web-{{timestamp}}"

  vpc_id    = "vpc-09f164c3e166e37e7"
  subnet_id = "subnet-024ef07de6aa7cadc"

  associate_public_ip_address = true

  run_tags = {
    Name      = "acs730-assignment2-packer-builder"
    Project   = "acs730-assignment2"
    ManagedBy = "Packer"
  }

  run_volume_tags = {
    Project   = "acs730-assignment2"
    ManagedBy = "Packer"
  }

  tags = {
    Name      = "acs730-assignment2-golden-web"
    Project   = "acs730-assignment2"
    ManagedBy = "Packer"
  }

  snapshot_tags = {
    Project   = "acs730-assignment2"
    ManagedBy = "Packer"
  }
}

build {
  name    = "assignment2-golden-web"
  sources = ["source.amazon-ebs.assignment2_web"]

  provisioner "shell" {
    inline = [
      "sudo dnf install -y httpd",
      "sudo systemctl enable httpd",
      "echo '<html><body><h1>ACS730 Assignment 2 Golden AMI</h1><p>Apache pre-installed with Packer.</p></body></html>' | sudo tee /var/www/html/index.html",
      "sudo systemctl start httpd"
    ]
  }
}
