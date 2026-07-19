data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_launch_template" "tomcat" {
  name_prefix = "${var.project_name}-tomcat-"

  image_id      = data.aws_ssm_parameter.al2023_ami.value
  instance_type = "t3.micro"

  iam_instance_profile {
    name = aws_iam_instance_profile.tomcat.name
  }

  vpc_security_group_ids = [
    aws_security_group.tomcat.id
  ]

  user_data = base64encode(templatefile("${path.module}/userdata.sh", {
    artifact_bucket = aws_s3_bucket.artifacts.id

    jdbc_url_b64 = base64encode(
      "jdbc:mysql://db.vprofile.internal:3306/${var.db_name}?useUnicode=true&characterEncoding=UTF-8&zeroDateTimeBehavior=convertToNull&sslMode=DISABLED&useSSL=false"
    )
    jdbc_user_b64     = base64encode(var.db_username)
    jdbc_password_b64 = base64encode(var.db_password)

    memcached_active_host_b64  = base64encode("cache.vprofile.internal")
    memcached_active_port_b64  = base64encode("11211")
    memcached_standby_host_b64 = base64encode("cache.vprofile.internal")
    memcached_standby_port_b64 = base64encode("11211")

    rabbitmq_host_b64     = base64encode("mq.vprofile.internal")
    rabbitmq_port_b64     = base64encode("5671")
    rabbitmq_user_b64     = base64encode(var.mq_username)
    rabbitmq_password_b64 = base64encode(var.mq_password)
    rabbitmq_ssl_b64      = base64encode("true")
  }))

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name = "${var.project_name}-tomcat"
    }
  }
}

resource "aws_autoscaling_group" "tomcat" {
  name = "${var.project_name}-tomcat-asg"

  min_size         = 2
  desired_capacity = 2
  max_size         = 4

  vpc_zone_identifier = [
    aws_subnet.private_app[0].id,
    aws_subnet.private_app[1].id
  ]

  target_group_arns = [
    aws_lb_target_group.tomcat.arn
  ]

  launch_template {
    id      = aws_launch_template.tomcat.id
    version = "$Latest"
  }

  health_check_type         = "ELB"
  health_check_grace_period = 300

  # Temporarily use EC2 health checks while troubleshooting
  # the Tomcat application deployment.

  tag {
    key                 = "Name"
    value               = "${var.project_name}-tomcat"
    propagate_at_launch = true
  }

  depends_on = [
    aws_s3_object.vprofile_war,
    aws_s3_object.db_backup,
    aws_route53_record.db,
    aws_route53_record.cache,
    aws_route53_record.mq
  ]

}
