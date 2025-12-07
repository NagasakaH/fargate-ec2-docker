# =============================================================================
# Outputs
# =============================================================================

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "ec2_docker_host_private_ip" {
  description = "EC2 Docker host private IP address"
  value       = aws_instance.docker_host.private_ip
}

output "ec2_docker_host_public_ip" {
  description = "EC2 Docker host public IP address"
  value       = aws_instance.docker_host.public_ip
}

output "docker_host_endpoint" {
  description = "Docker host endpoint for DOCKER_HOST environment variable"
  value       = "tcp://${aws_instance.docker_host.private_ip}:${var.docker_host_port}"
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = aws_ecr_repository.main.repository_url
}

output "ecs_cluster_name" {
  description = "ECS cluster name"
  value       = aws_ecs_cluster.main.name
}

output "ecs_service_name" {
  description = "ECS service name"
  value       = aws_ecs_service.docker_client.name
}

output "ssm_connect_command" {
  description = "Command to connect to EC2 via SSM"
  value       = "aws ssm start-session --target ${aws_instance.docker_host.id} --region ${var.aws_region}"
}

output "fargate_exec_command" {
  description = "Command to exec into Fargate task (replace TASK_ID)"
  value       = "aws ecs execute-command --cluster ${aws_ecs_cluster.main.name} --task TASK_ID --container docker-client --interactive --command /bin/sh"
}
