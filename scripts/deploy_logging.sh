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
SUDO_PASS="${DEVOPS_SUDO_PASS:?Error: DEVOPS_SUDO_PASS environment variable not set}"

echo "=========================================="
echo "Deploying ELK Stack (Logging)"
echo "=========================================="

# Create proper directory structure
ssh -o StrictHostKeyChecking=no devops@${MONITORING_SERVER} << ENDSSH
  echo '${SUDO_PASS}' | sudo -S rm -rf /opt/logging
  echo '${SUDO_PASS}' | sudo -S mkdir -p /opt/logging/logstash/pipeline
  echo '${SUDO_PASS}' | sudo -S mkdir -p /opt/logging/logstash/config
  echo '${SUDO_PASS}' | sudo -S mkdir -p /opt/logging/filebeat
  echo '${SUDO_PASS}' | sudo -S chown -R devops:devops /opt/logging
ENDSSH

# Copy Logstash pipeline
echo "Copying Logstash pipeline..."
scp -o StrictHostKeyChecking=no logging/logstash/pipeline/logstash.conf \
  devops@${MONITORING_SERVER}:/opt/logging/logstash/pipeline/

# Copy Logstash config
echo "Copying Logstash config..."
scp -o StrictHostKeyChecking=no logging/logstash/config/logstash.yml \
  devops@${MONITORING_SERVER}:/opt/logging/logstash/config/

# Copy Filebeat config
echo "Copying Filebeat configuration..."
scp -o StrictHostKeyChecking=no logging/filebeat/filebeat.yml \
  devops@${MONITORING_SERVER}:/opt/logging/filebeat/

# Restart Logstash
echo "Restarting Logstash..."
ssh -o StrictHostKeyChecking=no devops@${MONITORING_SERVER} 'cd /opt/monitoring && docker-compose restart logstash'

echo "Waiting for Logstash to start..."
sleep 10

# Check status
echo "=========================================="
echo "ELK Stack Status:"
echo "=========================================="
ssh -o StrictHostKeyChecking=no devops@${MONITORING_SERVER} 'cd /opt/monitoring && docker-compose ps | grep -E "elasticsearch|kibana|logstash"'

echo ""
echo "=========================================="
echo "Access URLs:"
echo "=========================================="
echo "Elasticsearch: http://192.168.56.17:9200"
echo "Kibana:        http://192.168.56.17:5601 (or http://localhost:5601)"
echo "Logstash:      192.168.56.17:5044 (Beats input)"
echo "=========================================="
echo "✓ ELK stack deployed successfully!"