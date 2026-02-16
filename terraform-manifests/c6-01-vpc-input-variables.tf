# VPC Input Variables

# VPC Name
variable "vpc_name" {
  description = "VPC Name"
  type        = string
  default     = "myvpc"
}

# VPC CIDR Block
variable "vpc_cidr_block" {
  description = "VPC CIDR Block"
  type        = string
  default     = "10.0.0.0/16"
}

# VPC Availability Zones
variable "vpc_availability_zones" {
  description = "VPC Availability Zones"
  type        = list(string)
  default     = ["us-west-2a", "us-west-2b"]
}

# VPC Public Subnets
variable "vpc_public_subnets" {
  description = "VPC Public Subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

# VPC Private Subnets - Web Tier
variable "vpc_private_subnets_web" {
  description = "VPC Private Subnets for Web Tier"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

# VPC Private Subnets - App Tier
variable "vpc_private_subnets_app" {
  description = "VPC Private Subnets for App Tier"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
}

# VPC Private Subnets - DB Tier
variable "vpc_private_subnets_db" {
  description = "VPC Private Subnets for DB Tier"
  type        = list(string)
  default     = ["10.0.31.0/24", "10.0.32.0/24"]
}

# VPC Enable NAT Gateway
variable "vpc_enable_nat_gateway" {
  description = "Enable NAT Gateways for Private Subnets"
  type        = bool
  default     = true
}

# VPC Single NAT Gateway
variable "vpc_single_nat_gateway" {
  description = "Enable only single NAT Gateway in one Availability Zone to save costs"
  type        = bool
  default     = true
}
