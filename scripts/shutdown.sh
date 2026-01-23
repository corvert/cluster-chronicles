#!/bin/bash
echo "🛑 Stopping all Docker containers..."
docker stop $(docker ps -aq)

echo "🛑 Stopping Minikube..."
minikube stop

echo "✅ Clean shutdown complete!"
