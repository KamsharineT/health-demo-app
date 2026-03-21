resource "aws_security_group" "alb_sg" {
  name        = "synapxe-alb-sg"
  description = "Allow HTTP/HTTPS from internet"
  vpc_id      = aws_vpc.app_vpc.id

  ingress {
    description = "allow http"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "allow https"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "synapxe-alb-sg" }
}

# Fargate tasks receive traffic from the ALB only; no SSH needed.
resource "aws_security_group" "app_sg" {
  name        = "synapxe-app-sg"
  description = "Allow app traffic from ALB; outbound to EFS and internet"
  vpc_id      = aws_vpc.app_vpc.id

  ingress {
    from_port       = var.app_container_port
    to_port         = var.app_container_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "synapxe-app-sg" }
}

# EFS mount targets accept NFS (2049) from Fargate tasks only.
resource "aws_security_group" "efs_sg" {
  name        = "synapxe-efs-sg"
  description = "Allow NFS from ECS tasks"
  vpc_id      = aws_vpc.app_vpc.id

  ingress {
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "synapxe-efs-sg" }
}

resource "aws_security_group" "bastion_sg" {
  name        = "synapxe-bastion-sg"
  description = "Allow SSH from trusted CIDR"
  vpc_id      = aws_vpc.app_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.bastion_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "synapxe-bastion-sg" }
}
