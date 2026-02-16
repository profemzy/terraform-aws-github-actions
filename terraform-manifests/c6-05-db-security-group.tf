# DB Tier Security Group
resource "aws_security_group" "db_sg" {
  name        = "${local.resource_name_prefix}-db-sg"
  description = "Security Group for DB Tier - Allow traffic from App tier"
  vpc_id      = module.vpc.vpc_id

  # Ingress Rules
  ingress {
    description     = "Allow MySQL from App Tier"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }

  ingress {
    description     = "Allow PostgreSQL from App Tier"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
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
      Name = "${local.resource_name_prefix}-db-sg"
    }
  )
}
