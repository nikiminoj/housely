# Terraform Configuration Guide

## Prerequisites

- AWS Account with appropriate credentials
- Terraform >= 1.0
- AWS CLI configured with credentials

## Project Structure

```
terraform/
├── providers.tf           # AWS provider configuration
├── variables.tf           # Root variables
├── main.tf               # Module composition
├── outputs.tf            # Root outputs
├── modules/
│   ├── networking/       # VPC, subnets, security groups
│   ├── rds/              # PostgreSQL database
│   ├── elasticache/      # Redis cache
│   ├── ecs/              # ECS cluster and services
│   └── monitoring/       # CloudWatch monitoring
└── environments/
    ├── dev/
    ├── staging/
    └── prod/
```

## Setup Instructions

### 1. Create S3 Bucket and DynamoDB Table for State Management

```bash
# Create S3 buckets for each environment
aws s3 mb s3://housely-tf-state-dev --region us-east-1
aws s3 mb s3://housely-tf-state-staging --region us-east-1
aws s3 mb s3://housely-tf-state-prod --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning \
  --bucket housely-tf-state-dev \
  --versioning-configuration Status=Enabled

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name housely-tf-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```

### 2. Update Docker Image References

Update the `container_image` in each environment's `terraform.tfvars`:

```hcl
container_image = "YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/housely:latest"
```

### 3. Initialize Terraform for Each Environment

```bash
# Development
cd terraform/environments/dev
terraform init \
  -backend-config="bucket=housely-tf-state-dev" \
  -backend-config="key=dev/terraform.tfstate" \
  -backend-config="region=us-east-1" \
  -backend-config="dynamodb_table=housely-tf-locks"

# Staging
cd ../staging
terraform init \
  -backend-config="bucket=housely-tf-state-staging" \
  -backend-config="key=staging/terraform.tfstate" \
  -backend-config="region=us-east-1" \
  -backend-config="dynamodb_table=housely-tf-locks"

# Production
cd ../prod
terraform init \
  -backend-config="bucket=housely-tf-state-prod" \
  -backend-config="key=prod/terraform.tfstate" \
  -backend-config="region=us-east-1" \
  -backend-config="dynamodb_table=housely-tf-locks"
```

### 4. Plan and Apply

```bash
# Development environment
cd terraform/environments/dev
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars

# View outputs
terraform output
```

## Important Notes

### Database Password Management

The RDS database password is automatically generated and stored in Terraform state. To retrieve it:

```bash
terraform output -raw rds_password
```

**IMPORTANT**: Never commit the state file to version control. The `.gitignore` should exclude:
- `.terraform/`
- `.terraform.lock.hcl`
- `*.tfvars.json` (if using JSON variables)
- `terraform.tfstate*`

### Environment Differences

| Component | Dev | Staging | Prod |
|-----------|-----|---------|------|
| Tasks | 1 | 2 | 3 |
| DB Class | db.t4g.micro | db.t4g.small | db.t4g.medium |
| DB Storage | 20GB | 50GB | 100GB |
| Cache Nodes | 1 | 2 | 3 |
| Multi-AZ DB | No | No | Yes |
| Backup Retention | 1 day | 7 days | 30 days |
| Log Retention | 7 days | 30 days | 30 days |

### Health Check Endpoint

The ECS service is configured with a health check at `/health`. Ensure your Rails application responds to this endpoint with a 200 status code:

```ruby
# config/routes.rb
get "/health", to: "health#show"

# app/controllers/health_controller.rb
class HealthController < ApplicationController
  skip_before_action :authenticate_user!
  
  def show
    render json: { status: "healthy" }
  end
end
```

### Database Migrations

After deploying with Terraform, run Rails migrations:

```bash
# Using ECS exec
aws ecs execute-command \
  --cluster housely-cluster-dev \
  --task <TASK_ID> \
  --container housely-app \
  --interactive \
  --command "/bin/bash -c 'cd /app && bundle exec rake db:migrate'"
```

### Scaling

To change the number of ECS tasks:

```bash
# Update the variable
terraform apply -var="desired_task_count=4"
```

### Destroying Infrastructure

```bash
cd terraform/environments/dev
terraform destroy -var-file=terraform.tfvars
```

## Troubleshooting

### State Lock Issues

If you encounter state lock errors:

```bash
# Unlock state (use with caution)
terraform force-unlock LOCK_ID
```

### View Current State

```bash
terraform state list
terraform state show module.rds.aws_db_instance.main
```

### Remote State Management

To pull the current remote state:

```bash
terraform state pull > state.json
```

## CI/CD Integration

For GitHub Actions or other CI/CD systems, ensure:

1. AWS credentials are securely stored as secrets
2. Terraform is initialized with backend configuration
3. Plan outputs are reviewed before applying
4. Use `terraform plan` for validation and `terraform apply` for deployment

Example GitHub Actions workflow:

```yaml
name: Terraform Deploy

on:
  push:
    branches: [main]
    paths: ['terraform/**']

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - uses: hashicorp/setup-terraform@v2
      - run: |
          cd terraform/environments/dev
          terraform init -backend-config=backend.tfvars
          terraform plan -var-file=terraform.tfvars
          terraform apply -auto-approve -var-file=terraform.tfvars
        env:
          AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
          AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
```
