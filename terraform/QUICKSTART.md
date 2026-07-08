# Terraform Quick Start

This guide will help you get started with the Housely Terraform infrastructure setup.

## Prerequisites

1. **AWS Account** - with appropriate permissions
2. **AWS CLI** - configured with credentials
3. **Terraform** - version 1.0 or higher

```bash
# Check installations
aws --version
terraform version
```

## 1. Initial Setup (One-time)

### Create AWS Backend Infrastructure

```bash
cd terraform
./manage.sh setup
```

This will:
- Create S3 buckets for state management (dev, staging, prod)
- Enable versioning on the buckets
- Create a DynamoDB table for state locking

### Verify Setup

```bash
aws s3 ls | grep housely-tf-state
aws dynamodb list-tables | grep housely-tf-locks
```

## 2. Configure Docker Image

Before deploying, update the Docker image reference in each environment:

```bash
# For development
sed -i 's/YOUR_AWS_ACCOUNT_ID/123456789012/g' terraform/environments/*/terraform.tfvars

# Or manually edit:
vim terraform/environments/dev/terraform.tfvars
# Update: container_image = "YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com/housely:latest"
```

## 3. Initialize Each Environment

```bash
# Development
./manage.sh init dev

# Staging
./manage.sh init staging

# Production
./manage.sh init prod
```

## 4. Deploy to Development (First Time)

```bash
# Plan the changes
./manage.sh plan dev

# Review the output, then apply
./manage.sh apply dev

# View the outputs (get ALB DNS, etc.)
./manage.sh output dev
```

## 5. Common Operations

### View Infrastructure Outputs

```bash
./manage.sh output dev
```

**Key outputs:**
- `alb_dns_name` - Your application URL
- `rds_endpoint` - Database connection string
- `redis_endpoint` - Cache connection string

### Scale the Application

```bash
cd terraform/environments/dev
terraform apply -var="desired_task_count=4"
```

### Update Container Image

```bash
cd terraform/environments/dev
terraform apply -var="container_image=YOUR_ECR_URI:new-tag"
```

### View Current State

```bash
./manage.sh state dev
```

### Destroy Infrastructure

```bash
./manage.sh destroy dev
```

## 6. Post-Deployment: Rails Setup

After Terraform creates the infrastructure, you need to:

### Get the Database Connection

```bash
DB_ENDPOINT=$(cd terraform/environments/dev && terraform output -raw rds_endpoint)
DB_PASSWORD=$(cd terraform/environments/dev && terraform output -raw rds_password)
echo "Connection string: postgresql://dbadmin:$DB_PASSWORD@$DB_ENDPOINT/housely_dev"
```

### Update Rails Configuration

1. Get the database URL and Redis URL from outputs
2. Set environment variables in your ECS task definition
3. Or update Rails credentials:

```bash
RAILS_ENV=development rails credentials:edit
```

### Run Database Migrations

Option 1: Using ECS Exec

```bash
# Get a running task ID
TASK_ID=$(aws ecs list-tasks \
  --cluster housely-cluster-dev \
  --service-name housely-service-dev \
  --query 'taskArns[0]' \
  --output text)

# Run migrations
aws ecs execute-command \
  --cluster housely-cluster-dev \
  --task $TASK_ID \
  --container housely-app \
  --command "bundle exec rake db:migrate" \
  --interactive
```

Option 2: Seed Database

```bash
aws ecs execute-command \
  --cluster housely-cluster-dev \
  --task $TASK_ID \
  --container housely-app \
  --command "bundle exec rake db:seed" \
  --interactive
```

## 7. Health Check Endpoint

Ensure your Rails app responds to the health check at `/health`:

```ruby
# config/routes.rb
get "/health", to: "health#check"

# app/controllers/health_controller.rb
class HealthController < ApplicationController
  skip_before_action :authenticate_user!, if: :proc { true }
  skip_authorization_check, if: :proc { true }
  
  def check
    render json: { status: "ok" }, status: :ok
  end
end
```

## 8. Verify Deployment

```bash
# Get the ALB DNS name
ALB_DNS=$(cd terraform/environments/dev && terraform output -raw alb_dns_name)

# Test health endpoint
curl http://$ALB_DNS/health

# Check CloudWatch logs
aws logs tail /ecs/housely-app-dev --follow
```

## 9. Scaling & Operations

### Auto-scaling is Already Configured

- **CPU**: Scales up when average CPU > 70%
- **Memory**: Scales up when average memory > 80%
- **Min tasks**: 1 (dev), 2 (staging), 3 (prod)
- **Max tasks**: 4 (all environments)

### View Metrics

```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=housely-service-dev \
                Name=ClusterName,Value=housely-cluster-dev \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-02T00:00:00Z \
  --period 3600 \
  --statistics Average
```

## 10. Cost Optimization Tips

### Development Environment

- Use smallest instance classes (t4g.micro)
- Reduce task count (1 task)
- Regular backups disabled

### Staging Environment

- Use small instance classes (t4g.small)
- 2 tasks for redundancy
- 7-day backup retention

### Production Environment

- Use medium instance classes (t4g.medium)
- 3 tasks for redundancy
- Multi-AZ enabled
- 30-day backup retention

## Troubleshooting

### State Lock Issues

```bash
# List locks
aws dynamodb scan --table-name housely-tf-locks

# Force unlock (use with caution)
cd terraform/environments/dev
terraform force-unlock LOCK_ID
```

### Can't Connect to Database

1. Check security group allows ECS to RDS:
   ```bash
   aws ec2 describe-security-groups --group-ids sg-xxxxx
   ```

2. Verify database is running:
   ```bash
   aws rds describe-db-instances --db-instance-identifier housely-db-dev
   ```

### Can't Access ALB

```bash
# Check target group health
aws elbv2 describe-target-health \
  --target-group-arn arn:aws:elasticloadbalancing:...

# Check ECS service status
aws ecs describe-services \
  --cluster housely-cluster-dev \
  --services housely-service-dev
```

### Terraform Plan Takes Too Long

Add `-compact-warnings` to skip some output:

```bash
./manage.sh plan dev
```

## Advanced Usage

### Using Terraform Workspaces

```bash
terraform workspace new prod
terraform workspace select prod
terraform plan -var-file=terraform.tfvars
```

### Importing Existing Resources

```bash
terraform import aws_db_instance.main housely-db-dev
```

### Custom VPC CIDR

Edit `terraform/modules/networking/main.tf` and update the VPC CIDR block before init.

## Next Steps

1. ✅ Run `./manage.sh setup`
2. ✅ Update Docker image references
3. ✅ Run `./manage.sh init dev`
4. ✅ Run `./manage.sh plan dev` and review
5. ✅ Run `./manage.sh apply dev`
6. ✅ Set up health check endpoint in Rails
7. ✅ Run database migrations
8. ✅ Test the application

For detailed information, see [README.md](README.md).
