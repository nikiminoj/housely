# ElastiCache Redis Module

resource "aws_elasticache_subnet_group" "main" {
  name       = "${var.project_name}-cache-subnet-group-${var.environment}"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-cache-subnet-group-${var.environment}"
  }
}

resource "aws_elasticache_cluster" "main" {
  cluster_id           = "${var.project_name}-cache-${var.environment}"
  engine               = "redis"
  node_type            = var.node_type
  num_cache_nodes      = var.num_cache_nodes
  parameter_group_name = aws_elasticache_parameter_group.main.name
  engine_version       = "7.0"
  port                 = 6379
  subnet_group_name    = aws_elasticache_subnet_group.main.name
  security_group_ids   = [var.security_group_id]

  at_rest_encryption_enabled = true
  transit_encryption_enabled = false
  
  automatic_failover_enabled = var.num_cache_nodes > 1 ? true : false
  
  maintenance_window = "sun:03:00-sun:04:00"
  notification_topic_arn = null

  tags = {
    Name = "${var.project_name}-cache-${var.environment}"
  }
}

resource "aws_elasticache_parameter_group" "main" {
  family = "redis7"
  name   = "${var.project_name}-cache-params-${var.environment}"

  parameter {
    name  = "maxmemory-policy"
    value = "allkeys-lru"
  }

  tags = {
    Name = "${var.project_name}-cache-params-${var.environment}"
  }
}
