variable "db_name" {
  description = "Initial MariaDB database name"
  type        = string
  default     = "accounts"
}

variable "db_username" {
  description = "MariaDB master username"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "MariaDB master password"
  type        = string
  sensitive   = true
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t4g.micro"
}