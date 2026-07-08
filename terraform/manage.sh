#!/bin/bash
# Helper script for managing Terraform infrastructure

set -e

ENVIRONMENTS=("dev" "staging" "prod")
TERRAFORM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_NAME="housely"
AWS_REGION="us-east-1"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Functions
print_help() {
    cat << EOF
Usage: $0 <command> [environment]

Commands:
  init        Initialize Terraform for an environment
  plan        Run terraform plan for an environment
  apply       Run terraform apply for an environment
  destroy     Run terraform destroy for an environment
  output      Show outputs for an environment
  state       Show state information for an environment
  fmt         Format all Terraform files
  validate    Validate Terraform configuration
  setup       Initial AWS setup (buckets and DynamoDB)

Examples:
  $0 init dev
  $0 plan staging
  $0 apply prod
  $0 destroy dev
  $0 setup

EOF
    exit 0
}

check_env() {
    local env=$1
    if [[ ! " ${ENVIRONMENTS[@]} " =~ " ${env} " ]]; then
        echo -e "${RED}Invalid environment: $env${NC}"
        echo "Valid environments: ${ENVIRONMENTS[*]}"
        exit 1
    fi
}

setup_aws() {
    echo -e "${YELLOW}Setting up AWS infrastructure...${NC}"
    
    for env in "${ENVIRONMENTS[@]}"; do
        bucket="housely-tf-state-${env}"
        echo -e "${GREEN}Creating S3 bucket: $bucket${NC}"
        
        aws s3 mb "s3://$bucket" --region "$AWS_REGION" 2>/dev/null || true
        
        aws s3api put-bucket-versioning \
            --bucket "$bucket" \
            --versioning-configuration Status=Enabled \
            --region "$AWS_REGION"
    done
    
    # Create DynamoDB table if it doesn't exist
    echo -e "${GREEN}Setting up DynamoDB table for state locking...${NC}"
    aws dynamodb create-table \
        --table-name housely-tf-locks \
        --attribute-definitions AttributeName=LockID,AttributeType=S \
        --key-schema AttributeName=LockID,KeyType=HASH \
        --billing-mode PAY_PER_REQUEST \
        --region "$AWS_REGION" 2>/dev/null || echo "Table already exists"
    
    echo -e "${GREEN}AWS setup complete!${NC}"
}

init_env() {
    local env=$1
    check_env "$env"
    
    local env_dir="$TERRAFORM_DIR/environments/$env"
    echo -e "${YELLOW}Initializing Terraform for $env...${NC}"
    
    cd "$env_dir"
    terraform init \
        -backend-config="bucket=housely-tf-state-${env}" \
        -backend-config="key=${env}/terraform.tfstate" \
        -backend-config="region=${AWS_REGION}" \
        -backend-config="dynamodb_table=housely-tf-locks"
    
    echo -e "${GREEN}Initialization complete for $env${NC}"
}

plan_env() {
    local env=$1
    check_env "$env"
    
    local env_dir="$TERRAFORM_DIR/environments/$env"
    echo -e "${YELLOW}Planning Terraform for $env...${NC}"
    
    cd "$env_dir"
    terraform plan -var-file=terraform.tfvars -out=tfplan
    
    echo -e "${GREEN}Plan saved to tfplan${NC}"
}

apply_env() {
    local env=$1
    check_env "$env"
    
    local env_dir="$TERRAFORM_DIR/environments/$env"
    echo -e "${YELLOW}Applying Terraform for $env...${NC}"
    echo -e "${RED}WARNING: This will create/modify AWS resources${NC}"
    read -p "Do you want to continue? (yes/no): " -r
    
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        cd "$env_dir"
        terraform apply -var-file=terraform.tfvars
        echo -e "${GREEN}Apply complete for $env${NC}"
    else
        echo "Cancelled"
    fi
}

destroy_env() {
    local env=$1
    check_env "$env"
    
    local env_dir="$TERRAFORM_DIR/environments/$env"
    echo -e "${YELLOW}Destroying Terraform for $env...${NC}"
    echo -e "${RED}WARNING: This will destroy AWS resources${NC}"
    read -p "Do you want to continue? (yes/no): " -r
    
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        cd "$env_dir"
        terraform destroy -var-file=terraform.tfvars
        echo -e "${GREEN}Destroy complete for $env${NC}"
    else
        echo "Cancelled"
    fi
}

output_env() {
    local env=$1
    check_env "$env"
    
    local env_dir="$TERRAFORM_DIR/environments/$env"
    cd "$env_dir"
    terraform output
}

state_env() {
    local env=$1
    check_env "$env"
    
    local env_dir="$TERRAFORM_DIR/environments/$env"
    cd "$env_dir"
    echo -e "${YELLOW}State resources for $env:${NC}"
    terraform state list
}

fmt_all() {
    echo -e "${YELLOW}Formatting all Terraform files...${NC}"
    terraform fmt -recursive "$TERRAFORM_DIR"
    echo -e "${GREEN}Formatting complete${NC}"
}

validate_all() {
    echo -e "${YELLOW}Validating Terraform configuration...${NC}"
    cd "$TERRAFORM_DIR"
    terraform init -backend=false > /dev/null 2>&1
    terraform validate
    echo -e "${GREEN}Validation complete${NC}"
}

# Main script
if [[ $# -eq 0 ]]; then
    print_help
fi

command=$1
environment=${2:-""}

case $command in
    init)
        if [[ -z "$environment" ]]; then
            echo -e "${RED}Environment required for init${NC}"
            exit 1
        fi
        init_env "$environment"
        ;;
    plan)
        if [[ -z "$environment" ]]; then
            echo -e "${RED}Environment required for plan${NC}"
            exit 1
        fi
        plan_env "$environment"
        ;;
    apply)
        if [[ -z "$environment" ]]; then
            echo -e "${RED}Environment required for apply${NC}"
            exit 1
        fi
        apply_env "$environment"
        ;;
    destroy)
        if [[ -z "$environment" ]]; then
            echo -e "${RED}Environment required for destroy${NC}"
            exit 1
        fi
        destroy_env "$environment"
        ;;
    output)
        if [[ -z "$environment" ]]; then
            echo -e "${RED}Environment required for output${NC}"
            exit 1
        fi
        output_env "$environment"
        ;;
    state)
        if [[ -z "$environment" ]]; then
            echo -e "${RED}Environment required for state${NC}"
            exit 1
        fi
        state_env "$environment"
        ;;
    fmt)
        fmt_all
        ;;
    validate)
        validate_all
        ;;
    setup)
        setup_aws
        ;;
    help)
        print_help
        ;;
    *)
        echo -e "${RED}Unknown command: $command${NC}"
        print_help
        ;;
esac
