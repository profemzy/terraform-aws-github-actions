# QA Environment Variables

# Generic Variables
business_divsion = "tcl"
environment      = "qa"
aws_region       = "us-west-2"

# VPC Variables
vpc_name                  = "myvpc"
vpc_cidr_block            = "10.2.0.0/16"
vpc_availability_zones    = ["us-west-2a", "us-west-2b"]
vpc_public_subnets        = ["10.2.1.0/24", "10.2.2.0/24"]
vpc_private_subnets_web   = ["10.2.11.0/24", "10.2.12.0/24"]
vpc_private_subnets_app   = ["10.2.21.0/24", "10.2.22.0/24"]
vpc_private_subnets_db    = ["10.2.31.0/24", "10.2.32.0/24"]
vpc_enable_nat_gateway    = true
vpc_single_nat_gateway    = true

# EC2 Instance Variables
instance_type      = "t3.small"
instance_keypair   = "terraform-key"
web_instance_count = 1
