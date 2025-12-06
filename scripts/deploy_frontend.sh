#!/bin/bash
# Deployment script for frontend on web servers
# Run this from your host machine with the server IP as argument
# Usage: ./deploy_frontend.sh <server_ip>
# Example: ./deploy_frontend.sh 192.168.56.12

set -e

SERVER_IP=${1:-192.168.56.12}

# Determine server name based on IP
if [ "$SERVER_IP" = "192.168.56.12" ]; then
  SERVER_NAME="web1"
elif [ "$SERVER_IP" = "192.168.56.13" ]; then
  SERVER_NAME="web2"
else
  SERVER_NAME="web-${SERVER_IP##*.}"  # Use last octet of IP
fi

echo "=== Deploying Frontend Container on $SERVER_IP (${SERVER_NAME}) ==="

# Sync frontend files to web server
echo "Syncing frontend files to $SERVER_IP..."
rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./frontend/ devops@$SERVER_IP:~/frontend/

# Deploy on the server
echo "Deploying on $SERVER_IP..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@$SERVER_IP << EOF
  cd ~/frontend

  # Stop and remove existing container if running
  docker stop frontend-app 2>/dev/null || true
  docker rm frontend-app 2>/dev/null || true

  # Build the Docker image
  echo "Building frontend Docker image..."
  docker build -t web-server:latest .

  # Run the container with SERVER_NAME environment variable
  echo "Starting frontend container as ${SERVER_NAME}..."
  docker run -d \
    --name frontend-app \
    --restart unless-stopped \
    -p 8080:8080 \
    -e SERVER_NAME=${SERVER_NAME} \
    web-server:latest

  # Check if container is running
  echo "Checking container status..."
  docker ps | grep frontend-app
EOF

echo "✅ Frontend deployment complete on $SERVER_IP!"
echo "Frontend available at: http://$SERVER_IP:8080"
