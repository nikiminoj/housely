terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    # Configure per environment with:
    # terraform init -backend-config="bucket=housely-tf-state-dev" \
    #                -backend-config="key=dev/terraform.tfstate" \
    #                -backend-config="region=us-east-1" \
    #                -backend-config="encrypt=true" \
    #                -backend-config="dynamodb_table=housely-tf-locks"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Terraform"
      CreatedAt   = formatdate("YYYY-MM-DD", timestamp())
    }
  }
}
