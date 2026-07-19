resource "aws_route53_zone" "private" {
  name = "vprofile.internal"

  vpc {
    vpc_id = aws_vpc.main.id
  }

  tags = {
    Name = "${var.project_name}-private-zone"
  }
}

resource "aws_route53_record" "db" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "db.vprofile.internal"
  type    = "CNAME"
  ttl     = 60

  records = [
    aws_db_instance.mariadb.address
  ]
}

resource "aws_route53_record" "cache" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "cache.vprofile.internal"
  type    = "CNAME"
  ttl     = 60

  records = [
    aws_elasticache_cluster.memcached.cache_nodes[0].address
  ]
}

resource "aws_route53_record" "mq" {
  zone_id = aws_route53_zone.private.zone_id
  name    = "mq.vprofile.internal"
  type    = "CNAME"
  ttl     = 60

  records = [
    replace(
      replace(aws_mq_broker.rabbitmq.instances[0].endpoints[0], "amqps://", ""),
      ":5671",
      ""
    )
  ]
}