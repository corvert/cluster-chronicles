#!/bin/bash
set -e

MONITORING_SERVER="192.168.56.17"
MONITORING_USER="devops"

echo "=========================================="
echo "Deploying Monitoring Stack"
echo "=========================================="

# Generate alertmanager config from template if needed
if [ ! -f monitoring/alertmanager/alertmanager.yml ]; then
    echo "Generating alertmanager.yml from environment variables..."
    ./scripts/generate_alertmanager_config.sh
fi

# Copy monitoring configuration to monitoring server
echo "Copying monitoring configurations..."
scp -r monitoring/* ${MONITORING_USER}@${MONITORING_SERVER}:/opt/monitoring/

# Start monitoring stack
echo "Starting Prometheus, Grafana, and Alertmanager..."
ssh ${MONITORING_USER}@${MONITORING_SERVER} << 'ENDSSH'
cd /opt/monitoring
docker-compose up -d

echo "Waiting for services to start..."
sleep 15

echo "=========================================="
echo "Monitoring Stack Status:"
echo "=========================================="
docker-compose ps

echo ""
echo "=========================================="
echo "Access URLs:"
echo "=========================================="
echo "Prometheus:   http://192.168.56.17:9090 (or http://localhost:9091)"
echo "Grafana:      http://192.168.56.17:3000 (or http://localhost:3000)"
echo "              Username: admin / Password: admin"
echo "Alertmanager: http://192.168.56.17:9093"
echo "=========================================="
ENDSSH

echo "✓ Monitoring stack deployed successfully!"
