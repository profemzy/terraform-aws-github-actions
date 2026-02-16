# Local Values
locals {
  # Resource name prefix
  resource_name_prefix = "${var.business_divsion}-${var.environment}"

  # Common tags
  common_tags = {
    Environment      = var.environment
    BusinessDivision = var.business_divsion
    ManagedBy        = "Terraform"
  }
}
