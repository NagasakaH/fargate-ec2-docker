#!/bin/bash
set -e

if [ -z "$1" ]; then
    echo "Usage: build-and-push.sh <image-name:tag> [dockerfile-path] [context-path]"
    exit 1
fi

IMAGE_NAME="$1"
DOCKERFILE="${2:-.}"
CONTEXT="${3:-.}"

echo "Building image: $IMAGE_NAME"
echo "Dockerfile: $DOCKERFILE"
echo "Context: $CONTEXT"

# Login to ECR first
ecr-login.sh

# Build the image
docker build -t "$IMAGE_NAME" -f "$DOCKERFILE/Dockerfile" "$CONTEXT"

# Push to ECR
docker push "$IMAGE_NAME"

echo "Image pushed successfully: $IMAGE_NAME"
