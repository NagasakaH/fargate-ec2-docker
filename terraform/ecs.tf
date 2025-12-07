# =============================================================================
# ECS Cluster and Fargate Service
# =============================================================================

# ECS Cluster
resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  configuration {
    execute_command_configuration {
      logging = "OVERRIDE"

      log_configuration {
        cloud_watch_log_group_name = aws_cloudwatch_log_group.ecs_exec.name
      }
    }
  }

  tags = {
    Name = "${var.project_name}-cluster"
  }
}

# CloudWatch Log Groups
resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = 7

  tags = {
    Name = "${var.project_name}-ecs-logs"
  }
}

resource "aws_cloudwatch_log_group" "ecs_exec" {
  name              = "/ecs/${var.project_name}/exec"
  retention_in_days = 7

  tags = {
    Name = "${var.project_name}-ecs-exec-logs"
  }
}

# ECS Task Definition
resource "aws_ecs_task_definition" "docker_client" {
  family                   = "${var.project_name}-docker-client"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.fargate_cpu
  memory                   = var.fargate_memory
  execution_role_arn       = aws_iam_role.ecs_task_execution.arn
  task_role_arn            = aws_iam_role.ecs_task.arn

  container_definitions = jsonencode([
    {
      name  = "docker-client"
      image = "${aws_ecr_repository.docker_client.repository_url}:latest"
      
      essential = true

      environment = [
        {
          name  = "DOCKER_HOST"
          value = "tcp://${aws_instance.docker_host.private_ip}:${var.docker_host_port}"
        },
        {
          name  = "AWS_DEFAULT_REGION"
          value = var.aws_region
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "docker-client"
        }
      }

      linuxParameters = {
        initProcessEnabled = true
      }
    }
  ])

  tags = {
    Name = "${var.project_name}-docker-client-task"
  }
}

# ECS Service
resource "aws_ecs_service" "docker_client" {
  name            = "${var.project_name}-docker-client"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.docker_client.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  enable_execute_command = true

  network_configuration {
    subnets          = aws_subnet.private[*].id
    security_groups  = [aws_security_group.fargate_tasks.id]
    assign_public_ip = false
  }

  # Ignore changes to desired_count for manual scaling
  lifecycle {
    ignore_changes = [desired_count]
  }

  tags = {
    Name = "${var.project_name}-docker-client-service"
  }

  depends_on = [
    aws_iam_role_policy.ecs_task_ecr,
    aws_iam_role_policy.ecs_task_exec
  ]
}
