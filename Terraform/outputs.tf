output "vpc_id" {
  value = aws_vpc.app_vpc.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_app_subnet_ids" {
  value = aws_subnet.private_app[*].id
}

output "private_db_subnet_ids" {
  value = aws_subnet.private_db[*].id
}

output "alb_dns" {
  value = aws_lb.alb.dns_name
}

output "efs_id" {
  value       = aws_efs_file_system.sqlite.id
  description = "EFS file system ID holding the SQLite database"
}

output "s3_bucket" {
  value = aws_s3_bucket.static.id
}

output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "ecr_repository_url" {
  value       = aws_ecr_repository.app.repository_url
  description = "Push your Docker image here before applying ECS service"
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.app.name
}

output "ecs_service_name" {
  value = aws_ecs_service.app.name
}

output "cloudfront_url" {
  value       = "https://${aws_cloudfront_distribution.frontend.domain_name}"
  description = "CloudFront URL for the React frontend"
}
