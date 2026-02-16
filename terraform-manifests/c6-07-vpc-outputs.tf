# VPC Outputs

# VPC ID
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

# VPC CIDR
output "vpc_cidr_block" {
  description = "VPC CIDR Block"
  value       = module.vpc.vpc_cidr_block
}

# Public Subnets
output "public_subnets" {
  description = "List of Public Subnet IDs"
  value       = module.vpc.public_subnets
}

# Private Subnets - Web Tier
output "private_subnets_web" {
  description = "List of Private Web Subnet IDs"
  value       = slice(module.vpc.private_subnets, 0, length(var.vpc_private_subnets_web))
}

# Private Subnets - App Tier
output "private_subnets_app" {
  description = "List of Private App Subnet IDs"
  value       = slice(module.vpc.private_subnets, length(var.vpc_private_subnets_web), length(var.vpc_private_subnets_web) + length(var.vpc_private_subnets_app))
}

# Private Subnets - DB Tier
output "private_subnets_db" {
  description = "List of Private DB Subnet IDs"
  value       = slice(module.vpc.private_subnets, length(var.vpc_private_subnets_web) + length(var.vpc_private_subnets_app), length(module.vpc.private_subnets))
}

# NAT Gateway IPs
output "nat_public_ips" {
  description = "List of NAT Gateway Public IPs"
  value       = module.vpc.nat_public_ips
}

# Security Group IDs
output "web_sg_id" {
  description = "Web Security Group ID"
  value       = aws_security_group.web_sg.id
}

output "app_sg_id" {
  description = "App Security Group ID"
  value       = aws_security_group.app_sg.id
}

output "db_sg_id" {
  description = "DB Security Group ID"
  value       = aws_security_group.db_sg.id
}

output "bastion_sg_id" {
  description = "Bastion Security Group ID"
  value       = aws_security_group.bastion_sg.id
}
