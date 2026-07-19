variable "project_name" {
  description = "Name used as a prefix for AWS resources"
  type        = string
  default     = "vprofile"
}

variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "AWS CLI profile used by Terraform"
  type        = string
  default     = "vprofile"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability Zones used by the project"
  type        = list(string)

  default = [
    "us-east-1a",
    "us-east-1b"
  ]
}


variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)

  default = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private application subnets"
  type        = list(string)

  default = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]
}

variable "private_data_subnet_cidrs" {
  description = "CIDR blocks for private data subnets"
  type        = list(string)

  default = [
    "10.0.21.0/24",
    "10.0.22.0/24"
  ]
}

variable "mq_username" {
  description = "Amazon MQ RabbitMQ administrator username"
  type        = string
  default     = "vprofile"
}

variable "mq_password" {
  description = "Amazon MQ RabbitMQ administrator password"
  type        = string
  sensitive   = true
}

variable "war_file_path" {
  description = "Local path to the VProfile WAR file uploaded to S3"
  type        = string
}

variable "db_backup_file_path" {
  description = "Local path to the VProfile database backup uploaded to S3"
  type        = string
}
