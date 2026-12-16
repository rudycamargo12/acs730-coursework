variable "workstation_security_group_id" {
  description = "Existing workstation security group"
  type        = string
}

resource "aws_vpc_security_group_ingress_rule" "backend_access" {
  security_group_id            = var.workstation_security_group_id
  referenced_security_group_id = aws_security_group.frontend.id

  description = "Private backend access from ${var.environment} frontend"
  ip_protocol = "tcp"
  from_port   = var.backend_port
  to_port     = var.backend_port

  tags = merge(local.common_tags, {
    Name = "${local.name}-backend-access"
  })
}
