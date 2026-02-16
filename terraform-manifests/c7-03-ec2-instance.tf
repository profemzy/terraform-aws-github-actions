# EC2 Instances - Web Tier

resource "aws_instance" "web" {
  count                  = var.web_instance_count
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  key_name               = var.instance_keypair
  subnet_id              = element(module.vpc.public_subnets, count.index)
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  user_data = file("${path.module}/app-scripts/web-init.sh")

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_name_prefix}-web-${count.index + 1}"
    }
  )
}
