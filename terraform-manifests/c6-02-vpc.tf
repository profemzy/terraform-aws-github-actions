# Create VPC using AWS VPC Module
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"  # Updated to latest stable (6.6.0 as of Feb 2026)

  # VPC Basic Details
  name = "${local.resource_name_prefix}-${var.vpc_name}"
  cidr = var.vpc_cidr_block

  azs                  = var.vpc_availability_zones
  public_subnets       = var.vpc_public_subnets
  private_subnets      = concat(var.vpc_private_subnets_web, var.vpc_private_subnets_app, var.vpc_private_subnets_db)

  # NAT Gateways - Outbound Communication
  enable_nat_gateway = var.vpc_enable_nat_gateway
  single_nat_gateway = var.vpc_single_nat_gateway

  # DNS Parameters
  enable_dns_hostnames = true
  enable_dns_support   = true

  # Additional tags for subnets
  public_subnet_tags = {
    Type = "Public Subnets"
  }

  private_subnet_tags = {
    Type = "Private Subnets"
  }

  # VPC Tags
  tags = local.common_tags

  vpc_tags = {
    Name = "${local.resource_name_prefix}-${var.vpc_name}"
  }
}
