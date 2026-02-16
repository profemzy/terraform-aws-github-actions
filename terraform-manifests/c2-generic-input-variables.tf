# Generic Input Variables

# Business Division
variable "business_divsion" {
  description = "Business Division (e.g., tcl - Technology Cloud)"
  type        = string
  default     = "tcl"
}

# Environment
variable "environment" {
  description = "Environment (dev, qa, stage, prod)"
  type        = string
  default     = "dev"
}

# AWS Region
variable "aws_region" {
  description = "AWS Region where resources will be created"
  type        = string
  default     = "us-west-2"
}
