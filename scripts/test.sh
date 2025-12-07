#!/bin/bash
# =============================================================================
# Test Script for Fargate Docker Environment
# =============================================================================
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TERRAFORM_DIR="$PROJECT_ROOT/terraform"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

# Get task ID
get_task_id() {
    cd "$TERRAFORM_DIR"
    CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    
    TASK_ARN=$(aws ecs list-tasks \
        --cluster "$CLUSTER_NAME" \
        --service-name "$(terraform output -raw ecs_service_name)" \
        --desired-status RUNNING \
        --query 'taskArns[0]' \
        --output text \
        --region "$REGION")
    
    if [ "$TASK_ARN" == "None" ] || [ -z "$TASK_ARN" ]; then
        log_error "No running tasks found"
        exit 1
    fi
    
    echo "${TASK_ARN##*/}"
}

# Test Docker connectivity from Fargate
test_docker_connectivity() {
    log_info "Testing Docker connectivity from Fargate..."
    
    cd "$TERRAFORM_DIR"
    CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    TASK_ID=$(get_task_id)
    
    log_info "Task ID: $TASK_ID"
    
    # Execute test command
    aws ecs execute-command \
        --cluster "$CLUSTER_NAME" \
        --task "$TASK_ID" \
        --container docker-client \
        --interactive \
        --command "/usr/local/bin/test-docker.sh" \
        --region "$REGION"
}

# Build sample app from Fargate
build_sample_app() {
    log_info "Building sample app from Fargate..."
    
    cd "$TERRAFORM_DIR"
    CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
    ECR_REPO=$(terraform output -raw ecr_repository_url)
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    TASK_ID=$(get_task_id)
    
    log_info "Task ID: $TASK_ID"
    log_info "ECR Repository: $ECR_REPO"
    
    # Create build script
    BUILD_SCRIPT=$(cat << 'EOFSCRIPT'
#!/bin/bash
set -e

# Create sample app
mkdir -p /workspace/sample-app
cd /workspace/sample-app

# Create Dockerfile
cat > Dockerfile << 'DOCKERFILE'
FROM python:3.12-slim
WORKDIR /app
RUN pip install --no-cache-dir flask
COPY app.py .
EXPOSE 8080
CMD ["python", "app.py"]
DOCKERFILE

# Create app
cat > app.py << 'APPPY'
from flask import Flask, jsonify
import os
app = Flask(__name__)
@app.route('/')
def hello():
    return jsonify({"message": "Hello from Fargate Docker!", "hostname": os.environ.get("HOSTNAME", "unknown")})
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
APPPY

echo "Files created. Building image..."
docker build -t test-app:latest .
echo "Build successful!"
docker images | grep test-app
EOFSCRIPT
    )
    
    # Execute build
    aws ecs execute-command \
        --cluster "$CLUSTER_NAME" \
        --task "$TASK_ID" \
        --container docker-client \
        --interactive \
        --command "sh -c '$BUILD_SCRIPT'" \
        --region "$REGION"
}

# Interactive shell into Fargate
shell() {
    log_info "Opening interactive shell in Fargate task..."
    
    cd "$TERRAFORM_DIR"
    CLUSTER_NAME=$(terraform output -raw ecs_cluster_name)
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    TASK_ID=$(get_task_id)
    
    log_info "Task ID: $TASK_ID"
    
    aws ecs execute-command \
        --cluster "$CLUSTER_NAME" \
        --task "$TASK_ID" \
        --container docker-client \
        --interactive \
        --command "/bin/bash" \
        --region "$REGION"
}

# SSM into EC2 Docker host
ssm_ec2() {
    log_info "Opening SSM session to EC2 Docker host..."
    
    cd "$TERRAFORM_DIR"
    REGION=$(terraform output -raw aws_region 2>/dev/null || echo "ap-northeast-1")
    
    eval "$(terraform output -raw ssm_connect_command)"
}

# Main
main() {
    case "${1:-test}" in
        test)
            test_docker_connectivity
            ;;
        build)
            build_sample_app
            ;;
        shell)
            shell
            ;;
        ssm)
            ssm_ec2
            ;;
        *)
            echo "Usage: $0 {test|build|shell|ssm}"
            echo ""
            echo "Commands:"
            echo "  test  - Test Docker connectivity from Fargate"
            echo "  build - Build sample app from Fargate"
            echo "  shell - Open interactive shell in Fargate task"
            echo "  ssm   - Open SSM session to EC2 Docker host"
            exit 1
            ;;
    esac
}

main "$@"
