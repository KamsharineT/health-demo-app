# --------------------------------------------------------------------------- #
# EFS – persistent SQLite storage
# Fargate tasks are ephemeral; EFS mounts survive restarts and redeployments.
# NOTE: SQLite does not support concurrent writes — keep desired_count = 1.
# --------------------------------------------------------------------------- #
resource "aws_efs_file_system" "sqlite" {
  creation_token = "synapxe-sqlite"
  encrypted      = true

  lifecycle_policy {
    transition_to_ia = "AFTER_30_DAYS"
  }
  tags = { Name = "synapxe-sqlite-efs" }
}

resource "aws_efs_mount_target" "sqlite" {
  count           = 2
  file_system_id  = aws_efs_file_system.sqlite.id
  subnet_id       = aws_subnet.private_app[count.index].id
  security_groups = [aws_security_group.efs_sg.id]
}

resource "aws_efs_access_point" "sqlite" {
  file_system_id = aws_efs_file_system.sqlite.id

  posix_user {
    uid = 1000
    gid = 1000
  }

  root_directory {
    path = "/data"
    creation_info {
      owner_uid   = 1000
      owner_gid   = 1000
      permissions = "755"
    }
  }
  tags = { Name = "synapxe-sqlite-ap" }
}

# --------------------------------------------------------------------------- #
# Route 53
# --------------------------------------------------------------------------- #
resource "aws_route53_zone" "primary" {
  count = var.domain_name != "" ? 1 : 0
  name  = var.domain_name
}

resource "aws_route53_record" "alb" {
  count   = var.domain_name != "" ? 1 : 0
  zone_id = aws_route53_zone.primary[0].zone_id
  name    = var.domain_name
  type    = "A"
  alias {
    name                   = aws_lb.alb.dns_name
    zone_id                = aws_lb.alb.zone_id
    evaluate_target_health = true
  }
}

# --------------------------------------------------------------------------- #
# S3 – static assets
# --------------------------------------------------------------------------- #
resource "aws_s3_bucket" "static" {
  bucket = var.s3_bucket_name
  tags   = { Name = "synapxe-static" }
}

resource "aws_s3_bucket_versioning" "static_versioning" {
  bucket = aws_s3_bucket.static.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "static_encryption" {
  bucket = aws_s3_bucket.static.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "static" {
  bucket                  = aws_s3_bucket.static.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --------------------------------------------------------------------------- #
# CloudFront – frontend SPA
# --------------------------------------------------------------------------- #
resource "aws_cloudfront_origin_access_control" "static" {
  name                              = "synapxe-static-oac"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "frontend" {
  enabled             = true
  default_root_object = "index.html"
  price_class         = "PriceClass_100"
  tags                = { Name = "synapxe-frontend" }

  # S3 origin for static frontend assets
  origin {
    domain_name              = aws_s3_bucket.static.bucket_regional_domain_name
    origin_id                = "s3-static"
    origin_access_control_id = aws_cloudfront_origin_access_control.static.id
  }

  # ALB origin for Django API — CloudFront → ALB over HTTP internally
  origin {
    domain_name = aws_lb.alb.dns_name
    origin_id   = "alb-api"
    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # API paths forwarded to ALB (no caching, all methods, headers/cookies passed through)
  dynamic "ordered_cache_behavior" {
    for_each = ["/api/*", "/login/", "/register/", "/refresh/", "/health/", "/admin/*"]
    content {
      path_pattern           = ordered_cache_behavior.value
      target_origin_id       = "alb-api"
      viewer_protocol_policy = "https-only"
      allowed_methods        = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
      cached_methods         = ["GET", "HEAD"]
      compress               = false

      forwarded_values {
        query_string = true
        headers      = ["Authorization", "Content-Type", "X-CSRFToken"]
        cookies { forward = "all" }
      }

      min_ttl     = 0
      default_ttl = 0
      max_ttl     = 0
    }
  }

  default_cache_behavior {
    target_origin_id       = "s3-static"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    forwarded_values {
      query_string = false
      cookies { forward = "none" }
    }
  }

  # SPA routing — serve index.html for 403/404 so React Router handles paths
  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }
  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  restrictions {
    geo_restriction { restriction_type = "none" }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

resource "aws_s3_bucket_policy" "static_cf" {
  bucket = aws_s3_bucket.static.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowCloudFront"
      Effect    = "Allow"
      Principal = { Service = "cloudfront.amazonaws.com" }
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.static.arn}/*"
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = aws_cloudfront_distribution.frontend.arn
        }
      }
    }]
  })
}

# --------------------------------------------------------------------------- #
# CloudWatch Logs
# --------------------------------------------------------------------------- #
resource "aws_cloudwatch_log_group" "app_logs" {
  name              = "/synapxe/app"
  retention_in_days = 14
}
