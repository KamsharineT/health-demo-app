# --------------------------------------------------------------------------- #
# ECR Repository
# --------------------------------------------------------------------------- #
resource "aws_ecr_repository" "app" {
  name                 = "synapxe-app"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Name = "synapxe-app-ecr" }
}

# --------------------------------------------------------------------------- #
# IAM – Task Execution Role
# (used by the ECS agent to pull images, write logs, and fetch secrets)
# --------------------------------------------------------------------------- #
resource "aws_iam_role" "ecs_task_execution_role" {
  name               = "synapxe-ecs-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

data "aws_iam_policy_document" "ecs_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy_attachment" "ecs_execution_managed" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "ecs_secrets_policy" {
  name   = "synapxe-ecs-secrets"
  role   = aws_iam_role.ecs_task_execution_role.id
  policy = data.aws_iam_policy_document.secrets_manager.json
}

data "aws_iam_policy_document" "secrets_manager" {
  statement {
    effect = "Allow"
    actions = [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret"
    ]
    resources = [var.secrets_manager_arn]
  }
}

# --------------------------------------------------------------------------- #
# IAM – Task Role
# (assumed by the application container itself for any AWS API calls)
# --------------------------------------------------------------------------- #
resource "aws_iam_role" "ecs_task_role" {
  name               = "synapxe-ecs-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json
}

resource "aws_iam_role_policy" "ecs_exec_policy" {
  name   = "synapxe-ecs-exec"
  role   = aws_iam_role.ecs_task_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel"
      ]
      Resource = "*"
    }]
  })
}

# --------------------------------------------------------------------------- #
# ECS Cluster
# --------------------------------------------------------------------------- #
resource "aws_ecs_cluster" "app" {
  name = "synapxe-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }
  tags = { Name = "synapxe-cluster" }
}

resource "aws_ecs_cluster_capacity_providers" "app" {
  cluster_name       = aws_ecs_cluster.app.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

# --------------------------------------------------------------------------- #
# ECS Task Definition
# --------------------------------------------------------------------------- #
resource "aws_ecs_task_definition" "app" {
  family                   = "synapxe-app"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.app_cpu
  memory                   = var.app_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn

  # EFS volume – SQLite file lives at /app/data/db.sqlite3 inside the container
  volume {
    name = "sqlite-data"
    efs_volume_configuration {
      file_system_id          = aws_efs_file_system.sqlite.id
      transit_encryption      = "ENABLED"
      authorization_config {
        access_point_id = aws_efs_access_point.sqlite.id
        iam             = "DISABLED"
      }
    }
  }

  container_definitions = jsonencode([
    {
      name      = "app"
      image     = var.app_image
      essential = true

      portMappings = [
        {
          containerPort = var.app_container_port
          protocol      = "tcp"
        }
      ]

      secrets = [
        {
          name      = "DJANGO_SECRET_KEY"
          valueFrom = "${var.secrets_manager_arn}:DJANGO_SECRET_KEY::"
        }
      ]

      environment = [
        { name = "DJANGO_SETTINGS_MODULE", value = "demo.settings" },
        { name = "DJANGO_ALLOWED_HOSTS",   value = "*" },
        { name = "DJANGO_DEBUG",           value = "False" },
        # SQLite file is stored on the EFS mount
        { name = "DB_PATH",                value = "/app/data/db.sqlite3" }
      ]

      mountPoints = [
        {
          sourceVolume  = "sqlite-data"
          containerPath = "/app/data"
          readOnly      = false
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.app_logs.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }

      healthCheck = {
        command     = ["CMD-SHELL", "curl -f http://localhost:${var.app_container_port}/health/ || exit 1"]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }
    }
  ])

  tags = { Name = "synapxe-app-task" }
}

# --------------------------------------------------------------------------- #
# ECS Service
# --------------------------------------------------------------------------- #
resource "aws_ecs_service" "app" {
  name                              = "synapxe-app-service"
  cluster                           = aws_ecs_cluster.app.id
  task_definition                   = aws_ecs_task_definition.app.arn
  desired_count                     = var.desired_count
  launch_type                       = "FARGATE"
  platform_version                  = "LATEST"
  health_check_grace_period_seconds = 60
  enable_execute_command            = true

  network_configuration {
    subnets          = aws_subnet.private_app[*].id
    security_groups  = [aws_security_group.app_sg.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app.arn
    container_name   = "app"
    container_port   = var.app_container_port
  }

  depends_on = [aws_lb_listener.http]

  tags = { Name = "synapxe-app-service" }
}

# --------------------------------------------------------------------------- #
# Application Load Balancer
# --------------------------------------------------------------------------- #
resource "aws_lb" "alb" {
  name                       = "synapxe-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [aws_security_group.alb_sg.id]
  subnets                    = aws_subnet.public[*].id
  enable_deletion_protection = false
  tags                       = { Name = "synapxe-alb" }
}

# target_type = "ip" is required for Fargate (tasks register by ENI IP, not instance ID)
resource "aws_lb_target_group" "app" {
  name        = "synapxe-app-tg"
  port        = var.app_container_port
  protocol    = "HTTP"
  vpc_id      = aws_vpc.app_vpc.id
  target_type = "ip"

  health_check {
    path                = "/health/"
    matcher             = "200-299"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 3
  }
  tags = { Name = "synapxe-app-tg" }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type = var.acm_certificate_arn != "" ? "redirect" : "forward"

    dynamic "redirect" {
      for_each = var.acm_certificate_arn != "" ? [1] : []
      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }

    dynamic "forward" {
      for_each = var.acm_certificate_arn != "" ? [] : [1]
      content {
        target_group {
          arn = aws_lb_target_group.app.arn
        }
      }
    }
  }
}

resource "aws_lb_listener" "https" {
  count             = var.acm_certificate_arn != "" ? 1 : 0
  load_balancer_arn = aws_lb.alb.arn
  port              = "443"
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.acm_certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# --------------------------------------------------------------------------- #
# WAF
# --------------------------------------------------------------------------- #
resource "aws_wafv2_web_acl" "web_acl" {
  name  = "synapxe-waf-acl"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "synapxeAcl"
    sampled_requests_enabled   = true
  }

  rule {
    name     = "RateLimit100"
    priority = 1

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit              = 1000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimit100"
      sampled_requests_enabled   = true
    }
  }
}

resource "aws_wafv2_web_acl_association" "alb_assoc" {
  resource_arn = aws_lb.alb.arn
  web_acl_arn  = aws_wafv2_web_acl.web_acl.arn
}

# --------------------------------------------------------------------------- #
# Bastion Host (retained for RDS maintenance access)
# --------------------------------------------------------------------------- #
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = var.bastion_instance_type
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.bastion_sg.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  tags                        = { Name = "synapxe-bastion" }
}
