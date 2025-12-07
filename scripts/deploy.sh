#!/bin/bash
# =============================================================================
# Deploy Script for Fargate Docker Environment
# =============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TERRAFORM_DIR="$PROJECT_ROOT/terraform"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed. Please install Terraform first."
        exit 1
    fi
    
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed. Please install AWS CLI first."
        exit 1
    fi
    
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS credentials are not configured. Please configure AWS CLI."
        exit 1
    fi
    
    log_info "All prerequisites are met."
}

# Initialize Terraform
init_terraform() {
    log_info "Initializing Terraform..."
    cd "$TERRAFORM_DIR"
    terraform init
}

# Plan Terraform changes
plan_terraform() {
    log_info "Planning Terraform changes..."
    cd "$TERRAFORM_DIR"
    terraform plan -out=tfplan
}

# Apply Terraform changes
apply_terraform() {
    log_info "Applying Terraform changes..."
    cd "$TERRAFORM_DIR"
    terraform apply tfplan
}

# Build and push Docker client image
build_docker_client() {
    log_info "Building Docker client image..."
    
    cd "$TERRAFORM_DIR"
    
    # Get ECR repository URL
    ECR_REPO=$(terraform output -raw ecr_repository_url 2>/dev/null | sed 's|/app$|/docker-client|')
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    
    if [ -z "$ECR_REPO" ]; then
        log_error "Could not get ECR repository URL. Make sure Terraform has been applied."
        exit 1
    fi
    
    log_info "ECR Repository: $ECR_REPO"
    
    # Login to ECR
    log_info "Logging in to ECR..."
    aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "${ECR_REPO%%/*}"
    
    # Build the image
    log_info "Building Docker image..."
    cd "$PROJECT_ROOT/docker/docker-client"
    docker build -t "${ECR_REPO}:latest" .
    
    # Push the image
    log_info "Pushing Docker image to ECR..."
    docker push "${ECR_REPO}:latest"
    
    log_info "Docker client image pushed successfully!"
}

# Update ECS service
update_ecs_service() {
    log_info "Updating ECS service..."
    
    cd "$TERRAFORM_DIR"
    CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
    SERVICE_NAME=$(terraform output -raw ecs_service_name)
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    
    aws ecs update-service \
        --cluster "$CLUSTER_NAME" \
        --service "$SERVICE_NAME" \
        --force-new-deployment \
        --region "$REGION" \
        > /dev/null
    
    log_info "ECS service update initiated. Waiting for deployment..."
    
    aws ecs wait services-stable \
        --cluster "$CLUSTER_NAME" \
        --services "$SERVICE_NAME" \
        --region "$REGION"
    
    log_info "ECS service is stable."
}

# Show connection information
show_info() {
    log_info "Deployment complete! Here's how to connect:"
    echo ""
    
    cd "$TERRAFORM_DIR"
    
    echo "=========================================="
    echo "EC2 Docker Host Connection (via SSM):"
    echo "=========================================="
    terraform output -raw ssm_connect_command
    echo ""
    echo ""
    
    echo "=========================================="
    echo "Fargate Task Exec Command:"
    echo "=========================================="
    echo "First, get the task ID:"
    CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
    echo "aws ecs list-tasks --cluster $CLUSTER_NAME --query 'taskArns[0]' --output text"
    echo ""
    echo "Then exec into the container:"
    terraform output -raw fargate_exec_command
    echo ""
    echo ""
    
    echo "=========================================="
    echo "Docker Host Endpoint:"
    echo "=========================================="
    terraform output -raw docker_host_endpoint
    echo ""
}

# Main execution
main() {
    echo "=========================================="
    echo "Fargate Docker Environment Deployment"
    echo "=========================================="
    echo ""
    
    case "${1:-deploy}" in
        init)
            check_prerequisites
            init_terraform
            ;;
        plan)
            check_prerequisites
            plan_terraform
            ;;
        apply)
            check_prerequisites
            apply_terraform
            ;;
        build)
            check_prerequisites
            build_docker_client
            ;;
        update)
            check_prerequisites
            update_ecs_service
            ;;
        info)
            show_info
            ;;
        deploy)
            check_prerequisites
            init_terraform
            plan_terraform
            apply_terraform
            build_docker_client
            update_ecs_service
            show_info
            ;;
        destroy)
            log_warn "This will destroy all resources!"
            read -p "Are you sure? (yes/no): " confirm
            if [ "$confirm" == "yes" ]; then
                cd "$TERRAFORM_DIR"
                terraform destroy
            else
                log_info "Destroy cancelled."
            fi
            ;;
        *)
            echo "Usage: $0 {init|plan|apply|build|update|info|deploy|destroy}"
            echo ""
            echo "Commands:"
            echo "  init    - Initialize Terraform"
            echo "  plan    - Plan Terraform changes"
            echo "  apply   - Apply Terraform changes"
            echo "  build   - Build and push Docker client image"
            echo "  update  - Update ECS service with new image"
            echo "  info    - Show connection information"
            echo "  deploy  - Full deployment (init, plan, apply, build, update)"
            echo "  destroy - Destroy all resources"
            exit 1
            ;;
    esac
}

main "$@"
