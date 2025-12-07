# =============================================================================
# Variables
# =============================================================================

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "fargate-docker"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

# VPC
variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# EC2
variable "ec2_instance_type" {
  description = "EC2 instance type for Docker host"
  type        = string
  default     = "t3.medium"
}

variable "ec2_key_name" {
  description = "EC2 key pair name (optional, for SSH access)"
  type        = string
  default     = ""
}

# Docker
variable "docker_host_port" {
  description = "Port for Docker daemon to listen on"
  type        = number
  default     = 2375
}

# Fargate
variable "fargate_cpu" {
  description = "Fargate task CPU units"
  type        = number
  default     = 256
}

variable "fargate_memory" {
  description = "Fargate task memory (MB)"
  type        = number
  default     = 512
}
