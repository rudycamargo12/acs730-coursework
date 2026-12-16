output "instance_id" {
  description = "Frontend EC2 instance ID"
  value       = aws_instance.frontend.id
}

output "private_ip" {
  description = "Frontend private IPv4 address"
  value       = aws_instance.frontend.private_ip
}

output "security_group_id" {
  description = "Frontend security group ID"
  value       = aws_security_group.frontend.id
}

output "website_url" {
  description = "Private frontend website URL"
  value       = "http://${aws_instance.frontend.private_ip}"
}
