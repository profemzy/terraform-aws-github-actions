# PROD Environment Variables

# Generic Variables
business_divsion = "tcl"
environment      = "prod"
aws_region       = "us-west-2"

# VPC Variables
vpc_name                  = "myvpc"
vpc_cidr_block            = "10.4.0.0/16"
vpc_availability_zones    = ["us-west-2a", "us-west-2b"]
vpc_public_subnets        = ["10.4.1.0/24", "10.4.2.0/24"]
vpc_private_subnets_web   = ["10.4.11.0/24", "10.4.12.0/24"]
vpc_private_subnets_app   = ["10.4.21.0/24", "10.4.22.0/24"]
vpc_private_subnets_db    = ["10.4.31.0/24", "10.4.32.0/24"]
vpc_enable_nat_gateway    = true
vpc_single_nat_gateway    = false  # Use NAT Gateway per AZ for prod

# EC2 Instance Variables
instance_type      = "t3.medium"
instance_keypair   = "terraform-key"
web_instance_count = 2
