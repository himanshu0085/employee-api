#!/bin/bash
apt update -y
apt install -y docker.io
systemctl start docker
usermod -aG docker ubuntu

docker run --name scylla -d --restart unless-stopped scylladb/scylla:5.1.11

