# Example Terraform Variables
# Copy this file to terraform.tfvars and modify as needed

aws_region        = "ap-northeast-1"
project_name      = "fargate-docker"
environment       = "dev"

# VPC
vpc_cidr = "10.0.0.0/16"

# EC2 Docker Host
ec2_instance_type = "t3.medium"
# ec2_key_name    = "your-key-pair"  # Uncomment if SSH access is needed

# Docker
docker_host_port = 2375

# Fargate
fargate_cpu    = 256
fargate_memory = 512
