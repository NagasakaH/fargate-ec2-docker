#!/bin/bash
set -e

REGION="${AWS_DEFAULT_REGION:-ap-northeast-1}"

echo "Getting ECR login token..."
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com
echo "ECR login successful!"
