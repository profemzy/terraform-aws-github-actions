# Terraform Block
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"  # Updated to latest stable (6.32.1 as of Feb 2026)
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.8"  # Updated to latest stable (3.8.1 as of Feb 2026)
    }
  }

  # Remote backend for Terraform state
  # Commented out for local development - state will be stored locally
  # Uncomment and configure for remote state storage in S3
  # backend "s3" {
  #   # These values will be provided via backend-config during terraform init
  #   # bucket         = "terraform-state-bucket-name"
  #   # key            = "environment/terraform.tfstate"
  #   # region         = "us-west-2"
  #   # dynamodb_table = "terraform-state-lock"
  #   # encrypt        = true
  # }
}

# AWS Provider
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment     = var.environment
      BusinessDivision = var.business_divsion
      ManagedBy       = "Terraform"
      Project         = "terraform-on-aws-github-actions"
    }
  }
}
