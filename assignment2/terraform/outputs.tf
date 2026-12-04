output "instance_id" {
  description = "Assignment 2 Ansible instance ID"
  value       = aws_instance.web.id
}

output "public_ip" {
  description = "Public IP address"
  value       = aws_instance.web.public_ip
}

output "website_url" {
  description = "HTTP URL for the web server"
  value       = "http://${aws_instance.web.public_dns}"
}

output "golden_instance_id" {
  description = "Golden AMI instance ID"
  value       = aws_instance.golden.id
}

output "golden_public_ip" {
  description = "Golden AMI instance public IP"
  value       = aws_instance.golden.public_ip
}
