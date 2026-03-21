variable "aws_region" {
  type    = string
  default = "us-east-1"
}

# --------------------------------------------------------------------------- #
# Bastion
# --------------------------------------------------------------------------- #
variable "bastion_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "key_name" {
  type        = string
  description = "EC2 key pair name for bastion SSH access"
}

variable "bastion_ssh_cidr" {
  type        = string
  description = "CIDR block allowed SSH access to the bastion host. Restrict to your IP, e.g. 203.0.113.10/32"
}

# --------------------------------------------------------------------------- #
# ECS / Fargate
# --------------------------------------------------------------------------- #
variable "app_image" {
  type        = string
  description = "Docker image URI for the app container, e.g. 123456789.dkr.ecr.us-east-1.amazonaws.com/synapxe-app:latest"
}

variable "app_cpu" {
  type        = number
  default     = 512
  description = "Fargate task CPU units (256 / 512 / 1024 / 2048 / 4096)"
}

variable "app_memory" {
  type        = number
  default     = 1024
  description = "Fargate task memory in MiB"
}

variable "app_container_port" {
  type        = number
  default     = 8000
  description = "Port the Django app listens on inside the container"
}

variable "desired_count" {
  type        = number
  default     = 2
  description = "Number of ECS task replicas to run"
}

# --------------------------------------------------------------------------- #
# ALB / TLS
# --------------------------------------------------------------------------- #
variable "acm_certificate_arn" {
  type        = string
  description = "ARN of the ACM certificate for HTTPS on the ALB. Leave empty to skip HTTPS listener."
  default     = ""
}

# --------------------------------------------------------------------------- #
# Secrets Manager
# --------------------------------------------------------------------------- #
variable "aws_secret_name" {
  type        = string
  description = "Name of the Secrets Manager secret (used for reference in scripts)"
}

variable "secrets_manager_arn" {
  type        = string
  description = "Full ARN of the Secrets Manager secret containing DJANGO_SECRET_KEY and DB_PASSWORD"
}

# --------------------------------------------------------------------------- #
# DNS / S3
# --------------------------------------------------------------------------- #
variable "domain_name" {
  type    = string
  default = "example.com"
}

variable "s3_bucket_name" {
  type    = string
  default = "synapxe-static-bucket-demo"
}
