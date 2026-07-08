# RDS PostgreSQL Module

resource "random_password" "db_password" {
  length  = 32
  special = true
}

resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group-${var.environment}"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group-${var.environment}"
  }
}

resource "aws_db_instance" "main" {
  identifier            = "${var.project_name}-db-${var.environment}"
  allocated_storage     = var.allocated_storage
  storage_type          = "gp3"
  engine                = "postgres"
  engine_version        = var.engine_version
  instance_class        = var.instance_class
  db_name               = "housely_${var.environment}"
  username              = "dbadmin"
  password              = random_password.db_password.result
  parameter_group_name  = aws_db_parameter_group.main.name
  db_subnet_group_name  = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.security_group_id]
  
  skip_final_snapshot       = var.environment == "dev" ? true : false
  final_snapshot_identifier = var.environment == "dev" ? null : "${var.project_name}-db-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"
  
  backup_retention_period = var.environment == "prod" ? 30 : var.environment == "staging" ? 7 : 1
  backup_window           = "03:00-04:00"
  maintenance_window      = "sun:04:00-sun:05:00"
  
  deletion_protection = var.environment == "prod" ? true : false
  
  multi_az            = var.environment == "prod" ? true : false
  publicly_accessible = false
  
  enabled_cloudwatch_logs_exports = ["postgresql"]
  
  tags = {
    Name = "${var.project_name}-db-${var.environment}"
  }
}

resource "aws_db_parameter_group" "main" {
  family = "postgres${floor(tonumber(var.engine_version))}"
  name   = "${var.project_name}-db-params-${var.environment}"

  parameter {
    name  = "log_connections"
    value = "1"
  }

  parameter {
    name  = "log_disconnections"
    value = "1"
  }

  parameter {
    name  = "log_statement"
    value = "all"
  }

  tags = {
    Name = "${var.project_name}-db-params-${var.environment}"
  }
}
