#!/bin/bash
set -e

# Load environment variables from .env file if it exists
if [ -f .env ]; then
    echo "Loading environment variables from .env file..."
    set -a
    source .env
    set +a
fi

MONITORING_SERVER="192.168.56.17"
MONITORING_USER="devops"
SUDO_PASS="${DEVOPS_SUDO_PASS:?Error: DEVOPS_SUDO_PASS environment variable not set}"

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
scp -o StrictHostKeyChecking=no -r monitoring/* ${MONITORING_USER}@${MONITORING_SERVER}:/opt/monitoring/

# Create logging directory structure (needed for docker-compose volumes)
echo "Creating logging directory structure..."
ssh -o StrictHostKeyChecking=no ${MONITORING_USER}@${MONITORING_SERVER} << ENDSSH
echo '${SUDO_PASS}' | sudo -S mkdir -p /opt/logging/logstash/pipeline /opt/logging/logstash/config /opt/logging/filebeat
echo '${SUDO_PASS}' | sudo -S chown -R devops:devops /opt/logging

# Create empty config files if they don't exist (prevents mount errors)
if [ ! -f /opt/logging/logstash/config/logstash.yml ]; then
  echo 'http.host: "0.0.0.0"' > /opt/logging/logstash/config/logstash.yml
fi

if [ ! -f /opt/logging/logstash/pipeline/logstash.conf ]; then
  cat > /opt/logging/logstash/pipeline/logstash.conf << 'EOF'
input {
  beats {
    port => 5044
  }
}

output {
  elasticsearch {
    hosts => ["elasticsearch:9200"]
    index => "logs-%{+YYYY.MM.dd}"
  }
}
EOF
fi
ENDSSH

# Start monitoring stack
echo "Starting Prometheus, Grafana, and Alertmanager..."
ssh -o StrictHostKeyChecking=no ${MONITORING_USER}@${MONITORING_SERVER} << 'ENDSSH'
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
