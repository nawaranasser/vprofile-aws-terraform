resource "aws_db_subnet_group" "rds" {
  name = "${var.project_name}-rds-subnet-group"

  subnet_ids = [
    aws_subnet.private_data[0].id,
    aws_subnet.private_data[1].id
  ]

  tags = {
    Name = "${var.project_name}-rds-subnet-group"
  }
}


resource "aws_elasticache_subnet_group" "cache" {
  name = "${var.project_name}-cache-subnet-group"

  subnet_ids = [
    aws_subnet.private_data[0].id,
    aws_subnet.private_data[1].id
  ]

  tags = {
    Name = "${var.project_name}-cache-subnet-group"
  }
}