module "networking" {
  source      = "./modules/networking"
  environment = var.environment
  project_name = var.project_name
}

module "rds" {
  source                    = "./modules/rds"
  environment               = var.environment
  project_name              = var.project_name
  vpc_id                    = module.networking.vpc_id
  private_subnet_ids        = module.networking.private_subnet_ids
  engine_version            = var.database_engine_version
  instance_class            = var.database_instance_class
  allocated_storage         = var.database_allocated_storage
  security_group_id         = module.networking.rds_security_group_id
}

module "elasticache" {
  source             = "./modules/elasticache"
  environment        = var.environment
  project_name       = var.project_name
  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnet_ids
  node_type          = var.cache_node_type
  num_cache_nodes    = var.cache_num_cache_nodes
  security_group_id  = module.networking.elasticache_security_group_id
}

module "ecs" {
  source              = "./modules/ecs"
  environment         = var.environment
  project_name        = var.project_name
  vpc_id              = module.networking.vpc_id
  private_subnet_ids  = module.networking.private_subnet_ids
  public_subnet_ids   = module.networking.public_subnet_ids
  container_image     = var.container_image
  container_port      = var.container_port
  desired_task_count  = var.desired_task_count
  security_group_id   = module.networking.ecs_security_group_id
  alb_security_group_id = module.networking.alb_security_group_id
  
  database_url        = "postgresql://${module.rds.db_username}:${module.rds.db_password}@${module.rds.db_endpoint}/housely_${var.environment}"
  redis_url           = "redis://${module.elasticache.redis_endpoint}:6379/0"
  
  log_group_name      = module.monitoring.log_group_name
}

module "monitoring" {
  source              = "./modules/monitoring"
  environment         = var.environment
  project_name        = var.project_name
  log_retention_days  = var.log_retention_days
  enable_monitoring   = var.enable_monitoring
  ecs_cluster_name    = module.ecs.cluster_name
  ecs_service_name    = module.ecs.service_name
  rds_db_instance_id  = module.rds.db_instance_id
  elasticache_cluster_id = module.elasticache.cluster_id
}
