#!/bin/bash
apt update -y
apt install -y docker.io
systemctl start docker
usermod -aG docker ubuntu

docker run -d --name redis -p 6379:6379 --restart unless-stopped redis:6

