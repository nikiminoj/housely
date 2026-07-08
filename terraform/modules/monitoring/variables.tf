variable "environment" {
  type = string
}

variable "project_name" {
  type = string
}

variable "log_retention_days" {
  type = number
}

variable "enable_monitoring" {
  type = bool
}

variable "ecs_cluster_name" {
  type = string
}

variable "ecs_service_name" {
  type = string
}

variable "rds_db_instance_id" {
  type = string
}

variable "elasticache_cluster_id" {
  type = string
}
