# =============================================================================
# Security Groups
# =============================================================================

# Security Group for EC2 Docker Host
resource "aws_security_group" "docker_host" {
  name        = "${var.project_name}-docker-host-sg"
  description = "Security group for EC2 Docker host"
  vpc_id      = aws_vpc.main.id

  # Docker daemon port from Fargate
  ingress {
    description     = "Docker daemon from Fargate"
    from_port       = var.docker_host_port
    to_port         = var.docker_host_port
    protocol        = "tcp"
    security_groups = [aws_security_group.fargate_tasks.id]
  }

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-docker-host-sg"
  }
}

# Security Group for Fargate Tasks
resource "aws_security_group" "fargate_tasks" {
  name        = "${var.project_name}-fargate-tasks-sg"
  description = "Security group for Fargate tasks"
  vpc_id      = aws_vpc.main.id

  # Allow all outbound traffic
  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-fargate-tasks-sg"
  }
}

# Security Group for VPC Endpoints
resource "aws_security_group" "vpc_endpoints" {
  name        = "${var.project_name}-vpc-endpoints-sg"
  description = "Security group for VPC endpoints"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTPS from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-vpc-endpoints-sg"
  }
}
