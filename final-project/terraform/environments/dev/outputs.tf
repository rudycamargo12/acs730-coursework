output "instance_id" {
  description = "Frontend instance ID"
  value       = module.frontend.instance_id
}

output "private_ip" {
  description = "Frontend private IP address"
  value       = module.frontend.private_ip
}

output "security_group_id" {
  description = "Frontend security group ID"
  value       = module.frontend.security_group_id
}

output "website_url" {
  description = "Private frontend website URL"
  value       = module.frontend.website_url
}
