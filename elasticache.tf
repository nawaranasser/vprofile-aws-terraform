resource "aws_elasticache_cluster" "memcached" {
  cluster_id = "${var.project_name}-memcached"

  engine          = "memcached"
  node_type       = "cache.t4g.micro"
  num_cache_nodes = 1
  port            = 11211

  subnet_group_name  = aws_elasticache_subnet_group.cache.name
  security_group_ids = [aws_security_group.cache.id]

  apply_immediately = true

  tags = {
    Name = "${var.project_name}-memcached"
  }
}