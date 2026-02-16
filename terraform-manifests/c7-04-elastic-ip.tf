# Elastic IP for Web Instances
resource "aws_eip" "web_eip" {
  count    = var.web_instance_count
  instance = aws_instance.web[count.index].id
  domain   = "vpc"

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_name_prefix}-web-eip-${count.index + 1}"
    }
  )

  # EIP depends on internet gateway
  depends_on = [module.vpc, aws_instance.web]
}
