

output "aws_region" {
  description = "AWS region used by Terraform"
  value       = data.aws_region.current.name
}

output "project_name" {
  description = "Project name"
  value       = var.project_name
}

output "vpc_id" {
  description = "ID of the VProfile VPC"
  value       = aws_vpc.main.id
}

output "artifact_bucket_name" {
  description = "S3 bucket used to store the application WAR"
  value       = aws_s3_bucket.artifacts.id
}

output "alb_dns_name" {
  description = "Public DNS name of the Application Load Balancer"
  value       = aws_lb.app.dns_name
}

output "alb_url" {
  description = "Public URL of the VProfile application"
  value       = "http://${aws_lb.app.dns_name}"
}

output "rds_endpoint" {
  description = "Private RDS MariaDB endpoint"
  value       = aws_db_instance.mariadb.address
}

output "cache_endpoint" {
  description = "Private ElastiCache Memcached endpoint"
  value       = aws_elasticache_cluster.memcached.cache_nodes[0].address
}

output "mq_private_dns" {
  description = "Private RabbitMQ DNS name used by the application"
  value       = aws_route53_record.mq.fqdn
}

output "autoscaling_group_name" {
  description = "Tomcat Auto Scaling Group name"
  value       = aws_autoscaling_group.tomcat.name
}
