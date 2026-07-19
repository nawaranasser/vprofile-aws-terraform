resource "aws_mq_broker" "rabbitmq" {
  broker_name = "${var.project_name}-rabbitmq"

  engine_type        = "RabbitMQ"
  engine_version     = "3.13"
  host_instance_type = "mq.m7g.medium"
  deployment_mode    = "SINGLE_INSTANCE"

  publicly_accessible = false

  subnet_ids = [
    aws_subnet.private_data[0].id
  ]

  security_groups = [
    aws_security_group.mq.id
  ]

  user {
    username = var.mq_username
    password = var.mq_password
  }

  auto_minor_version_upgrade = true

  tags = {
    Name = "${var.project_name}-rabbitmq"
  }
}


