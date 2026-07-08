# CloudWatch Monitoring Module

resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${var.project_name}-app-${var.environment}"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.project_name}-app-logs-${var.environment}"
  }
}

# RDS Enhanced Monitoring
resource "aws_cloudwatch_log_group" "rds" {
  name              = "/aws/rds/instance/${var.project_name}-db-${var.environment}/postgresql"
  retention_in_days = var.log_retention_days

  tags = {
    Name = "${var.project_name}-rds-logs-${var.environment}"
  }
}

# CloudWatch Alarms for ECS
resource "aws_cloudwatch_metric_alarm" "ecs_cpu" {
  count             = var.enable_monitoring ? 1 : 0
  alarm_name        = "${var.project_name}-ecs-cpu-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods = 2
  metric_name        = "CPUUtilization"
  namespace          = "AWS/ECS"
  period             = 300
  statistic          = "Average"
  threshold          = 80
  alarm_description  = "ECS CPU utilization is high"

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_name
  }

  tags = {
    Name = "${var.project_name}-ecs-cpu-alarm-${var.environment}"
  }
}

resource "aws_cloudwatch_metric_alarm" "ecs_memory" {
  count             = var.enable_monitoring ? 1 : 0
  alarm_name        = "${var.project_name}-ecs-memory-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods = 2
  metric_name        = "MemoryUtilization"
  namespace          = "AWS/ECS"
  period             = 300
  statistic          = "Average"
  threshold          = 80
  alarm_description  = "ECS memory utilization is high"

  dimensions = {
    ClusterName = var.ecs_cluster_name
    ServiceName = var.ecs_service_name
  }

  tags = {
    Name = "${var.project_name}-ecs-memory-alarm-${var.environment}"
  }
}

# RDS CPU Alarm
resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  count             = var.enable_monitoring ? 1 : 0
  alarm_name        = "${var.project_name}-rds-cpu-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods = 2
  metric_name        = "CPUUtilization"
  namespace          = "AWS/RDS"
  period             = 300
  statistic          = "Average"
  threshold          = 80
  alarm_description  = "RDS CPU utilization is high"

  dimensions = {
    DBInstanceIdentifier = var.rds_db_instance_id
  }

  tags = {
    Name = "${var.project_name}-rds-cpu-alarm-${var.environment}"
  }
}

# ElastiCache CPU Alarm
resource "aws_cloudwatch_metric_alarm" "elasticache_cpu" {
  count             = var.enable_monitoring ? 1 : 0
  alarm_name        = "${var.project_name}-cache-cpu-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods = 2
  metric_name        = "CPUUtilization"
  namespace          = "AWS/ElastiCache"
  period             = 300
  statistic          = "Average"
  threshold          = 75
  alarm_description  = "ElastiCache CPU utilization is high"

  dimensions = {
    CacheClusterId = var.elasticache_cluster_id
  }

  tags = {
    Name = "${var.project_name}-cache-cpu-alarm-${var.environment}"
  }
}

# Dashboard
resource "aws_cloudwatch_dashboard" "main" {
  count          = var.enable_monitoring ? 1 : 0
  dashboard_name = "${var.project_name}-${var.environment}"

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/ECS", "CPUUtilization", { stat = "Average" }],
            [".", "MemoryUtilization", { stat = "Average" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ECS Metrics"
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/RDS", "CPUUtilization", { stat = "Average" }],
            [".", "DatabaseConnections", { stat = "Sum" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "RDS Metrics"
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/ElastiCache", "CPUUtilization", { stat = "Average" }],
            [".", "NetworkBytesIn", { stat = "Sum" }],
            [".", "NetworkBytesOut", { stat = "Sum" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "ElastiCache Metrics"
        }
      }
    ]
  })
}

data "aws_region" "current" {}
