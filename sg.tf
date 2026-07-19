resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Allow HTTP traffic from the internet"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"

  description = "Allow HTTP from the internet"
}


resource "aws_vpc_security_group_egress_rule" "alb_all_outbound" {
  security_group_id = aws_security_group.alb.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic"
}

resource "aws_security_group" "tomcat" {
  name        = "${var.project_name}-tomcat-sg"
  description = "Allow Tomcat traffic from the ALB"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-tomcat-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "tomcat_from_alb" {
  security_group_id = aws_security_group.tomcat.id

  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 8080
  to_port                      = 8080
  ip_protocol                  = "tcp"

  description = "Allow Tomcat traffic from the ALB"
}

resource "aws_vpc_security_group_egress_rule" "tomcat_all_outbound" {
  security_group_id = aws_security_group.tomcat.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic"
}

resource "aws_security_group" "rds" {
  name        = "${var.project_name}-rds-sg"
  description = "Allow MariaDB traffic from Tomcat"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-rds-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "rds_from_tomcat" {
  security_group_id = aws_security_group.rds.id

  referenced_security_group_id = aws_security_group.tomcat.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"

  description = "Allow MariaDB traffic from Tomcat"
}

resource "aws_vpc_security_group_egress_rule" "rds_all_outbound" {
  security_group_id = aws_security_group.rds.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic"
}

resource "aws_security_group" "cache" {
  name        = "${var.project_name}-cache-sg"
  description = "Allow Memcached traffic from Tomcat"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-cache-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "cache_from_tomcat" {
  security_group_id = aws_security_group.cache.id

  referenced_security_group_id = aws_security_group.tomcat.id
  from_port                    = 11211
  to_port                      = 11211
  ip_protocol                  = "tcp"

  description = "Allow Memcached traffic from Tomcat"
}

resource "aws_vpc_security_group_egress_rule" "cache_all_outbound" {
  security_group_id = aws_security_group.cache.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic"
}

resource "aws_security_group" "mq" {
  name        = "${var.project_name}-mq-sg"
  description = "Allow RabbitMQ TLS traffic from Tomcat"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-mq-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "mq_from_tomcat" {
  security_group_id = aws_security_group.mq.id

  referenced_security_group_id = aws_security_group.tomcat.id
  from_port                    = 5671
  to_port                      = 5671
  ip_protocol                  = "tcp"

  description = "Allow RabbitMQ TLS traffic from Tomcat"
}

resource "aws_vpc_security_group_egress_rule" "mq_all_outbound" {
  security_group_id = aws_security_group.mq.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"

  description = "Allow all outbound traffic"
}

