# Bastion Host Security Group
resource "aws_security_group" "bastion_sg" {
  name        = "${local.resource_name_prefix}-bastion-sg"
  description = "Security Group for Bastion Host - Allow SSH"
  vpc_id      = module.vpc.vpc_id

  # Ingress Rules
  ingress {
    description = "Allow SSH from Internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress Rule - Allow all outbound
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_name_prefix}-bastion-sg"
    }
  )
}
