# App Tier Security Group
resource "aws_security_group" "app_sg" {
  name        = "${local.resource_name_prefix}-app-sg"
  description = "Security Group for App Tier - Allow traffic from Web tier"
  vpc_id      = module.vpc.vpc_id

  # Ingress Rules
  ingress {
    description     = "Allow App Port from Web Tier"
    from_port       = 8080
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  ingress {
    description     = "Allow SSH from Web Tier"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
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
      Name = "${local.resource_name_prefix}-app-sg"
    }
  )
}
