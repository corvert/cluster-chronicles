#!/bin/bash
# Deployment script for backend on app server
# Run this from your host machine (not on the server)

set -e

echo "=== Deploying Backend Container on App Server ==="

# Sync backend files to app server
echo "Syncing backend files to app server..."
rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./backend/ devops@192.168.56.11:~/backend/

# Deploy on the server
echo "Deploying on app server..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@192.168.56.11 << 'EOF'
  cd ~/backend

  # Stop and remove existing container if running
  docker stop backend-api 2>/dev/null || true
  docker rm backend-api 2>/dev/null || true

  # Build the Docker image
  echo "Building backend Docker image..."
  docker build -t app-server:latest .

  # Run the container
  echo "Starting backend container..."
  docker run -d \
    --name backend-api \
    --restart unless-stopped \
    -p 5000:5000 \
    -e SERVER_NAME=app \
    app-server:latest

  # Check if container is running
  echo "Checking container status..."
  docker ps | grep backend-api
EOF

echo "✅ Backend deployment complete!"
echo "Backend API available at: http://192.168.56.11:5000/metrics"
