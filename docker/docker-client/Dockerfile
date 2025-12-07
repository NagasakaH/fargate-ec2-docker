# Docker Client Image for Fargate
# This image contains only the Docker CLI (client) without the daemon
FROM alpine:3.19

# Install Docker CLI, AWS CLI, and useful tools
RUN apk add --no-cache \
    docker-cli \
    docker-cli-buildx \
    aws-cli \
    bash \
    curl \
    git \
    jq \
    openssh-client \
    && rm -rf /var/cache/apk/*

# Create a working directory
WORKDIR /workspace

# Copy scripts
COPY scripts/ /usr/local/bin/

# Make scripts executable
RUN chmod +x /usr/local/bin/*.sh

# Keep container running
CMD ["tail", "-f", "/dev/null"]
