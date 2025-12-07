#!/bin/bash
set -e

echo "Testing Docker connectivity..."
echo "DOCKER_HOST: ${DOCKER_HOST:-not set}"

if [ -z "$DOCKER_HOST" ]; then
    echo "ERROR: DOCKER_HOST environment variable is not set"
    exit 1
fi

echo ""
echo "Attempting to connect to Docker daemon..."
if docker info > /dev/null 2>&1; then
    echo "SUCCESS: Connected to Docker daemon!"
    echo ""
    docker version
else
    echo "FAILED: Cannot connect to Docker daemon at $DOCKER_HOST"
    exit 1
fi
