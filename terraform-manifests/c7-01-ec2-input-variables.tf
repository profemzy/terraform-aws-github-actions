# EC2 Instance Input Variables

# EC2 Instance Type
variable "instance_type" {
  description = "EC2 Instance Type"
  type        = string
  default     = "t3.micro"
}

# EC2 Instance Key Pair
variable "instance_keypair" {
  description = "EC2 Key Pair for SSH access"
  type        = string
  default     = "terraform-key"
}

# EC2 Instance Count
variable "web_instance_count" {
  description = "Number of EC2 instances in Web tier"
  type        = number
  default     = 1
}
