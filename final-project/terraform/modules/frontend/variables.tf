variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "vpc_id" {
  description = "Existing VPC ID"
  type        = string
}

variable "subnet_id" {
  description = "Frontend subnet ID"
  type        = string
}

variable "ami_id" {
  description = "Amazon Linux 2023 AMI ID"
  type        = string
}

variable "instance_type" {
  description = "Frontend EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "workstation_private_ip" {
  description = "Workstation private IPv4 address"
  type        = string
}

variable "backend_port" {
  description = "Private Kubernetes backend proxy port"
  type        = number
}

variable "instance_profile" {
  description = "Existing IAM instance profile"
  type        = string
  default     = "LabInstanceProfile"
}
