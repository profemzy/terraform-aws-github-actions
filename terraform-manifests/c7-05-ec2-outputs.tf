# EC2 Instance Outputs

# EC2 Instance IDs
output "web_instance_ids" {
  description = "List of Web EC2 Instance IDs"
  value       = aws_instance.web[*].id
}

# EC2 Instance Public IPs
output "web_instance_public_ips" {
  description = "List of Web EC2 Instance Public IPs"
  value       = aws_eip.web_eip[*].public_ip
}

# EC2 Instance Private IPs
output "web_instance_private_ips" {
  description = "List of Web EC2 Instance Private IPs"
  value       = aws_instance.web[*].private_ip
}

# EC2 Instance Public DNS
output "web_instance_public_dns" {
  description = "List of Web EC2 Instance Public DNS"
  value       = aws_eip.web_eip[*].public_dns
}
