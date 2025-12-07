#!/bin/bash
set -ex

# Update system
dnf update -y

# Install Docker
dnf install -y docker

# Start and enable Docker
systemctl start docker
systemctl enable docker

# Configure Docker daemon to listen on TCP port
mkdir -p /etc/docker
cat > /etc/docker/daemon.json <<EOF
{
  "hosts": ["unix:///var/run/docker.sock", "tcp://0.0.0.0:${docker_port}"],
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m",
    "max-file": "3"
  },
  "storage-driver": "overlay2"
}
EOF

# Override systemd service to remove -H flag conflict
mkdir -p /etc/systemd/system/docker.service.d
cat > /etc/systemd/system/docker.service.d/override.conf <<EOF
[Service]
ExecStart=
ExecStart=/usr/bin/dockerd
EOF

# Reload and restart Docker
systemctl daemon-reload
systemctl restart docker

# Install AWS CLI v2 (for ECR login)
dnf install -y aws-cli

# Configure ECR credential helper
amazon-linux-extras install -y docker 2>/dev/null || true

# Create a script for ECR login
cat > /usr/local/bin/ecr-login.sh <<'EOFSCRIPT'
#!/bin/bash
REGION="${aws_region}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com
EOFSCRIPT
chmod +x /usr/local/bin/ecr-login.sh

# Run ECR login
/usr/local/bin/ecr-login.sh || echo "ECR login will be available after IAM role is attached"

# Setup cron job for ECR login refresh (every 6 hours)
echo "0 */6 * * * root /usr/local/bin/ecr-login.sh >> /var/log/ecr-login.log 2>&1" > /etc/cron.d/ecr-login

# Install SSM agent (should be pre-installed on AL2023)
dnf install -y amazon-ssm-agent
systemctl enable amazon-ssm-agent
systemctl start amazon-ssm-agent

# Log completion
echo "Docker host setup completed at $(date)" >> /var/log/docker-host-setup.log
