#!/bin/bash
apt update -y
apt install -y docker.io
systemctl start docker
usermod -aG docker ubuntu

APP_IMAGE="${app_image}"
SCYLLA_HOST="${scylla_private_ip}"
REDIS_HOST="${redis_private_ip}"

docker run -d --name employee-api \
  -e SCYLLA_HOST="$SCYLLA_HOST" \
  -e REDIS_HOST="$REDIS_HOST" \
  -p 8080:8080 \
  --restart unless-stopped \
  ${APP_IMAGE}

