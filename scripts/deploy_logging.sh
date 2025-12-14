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

# Install and configure Filebeat
echo "=========================================="
echo "Installing Filebeat..."
echo "=========================================="
ssh -o StrictHostKeyChecking=no devops@${MONITORING_SERVER} << ENDSSH
# Check if Filebeat is already installed
if ! command -v filebeat &> /dev/null; then
  echo "Installing Filebeat..."
  
  # Download GPG key
  wget -qO /tmp/elastic-key.asc https://artifacts.elastic.co/GPG-KEY-elasticsearch
  
  # Add key using sudo with password
  echo '${SUDO_PASS}' | sudo -S mkdir -p /usr/share/keyrings
  echo '${SUDO_PASS}' | sudo -S sh -c 'cat /tmp/elastic-key.asc > /usr/share/keyrings/elastic.asc'
  rm /tmp/elastic-key.asc
  
  # Add Elastic repository
  echo '${SUDO_PASS}' | sudo -S sh -c 'echo "deb [signed-by=/usr/share/keyrings/elastic.asc] https://artifacts.elastic.co/packages/8.x/apt stable main" > /etc/apt/sources.list.d/elastic-8.x.list'
  
  # Update package list
  echo '${SUDO_PASS}' | sudo -S apt update
  
  # Install Filebeat
  echo '${SUDO_PASS}' | sudo -S DEBIAN_FRONTEND=noninteractive apt install -y filebeat
else
  echo "Filebeat already installed, skipping installation"
fi

# Configure Filebeat
echo "Configuring Filebeat..."
echo '${SUDO_PASS}' | sudo -S cp /opt/logging/filebeat/filebeat.yml /etc/filebeat/filebeat.yml
echo '${SUDO_PASS}' | sudo -S chown root:root /etc/filebeat/filebeat.yml
echo '${SUDO_PASS}' | sudo -S chmod 644 /etc/filebeat/filebeat.yml

# Enable and start Filebeat
echo '${SUDO_PASS}' | sudo -S systemctl enable filebeat
echo '${SUDO_PASS}' | sudo -S systemctl restart filebeat
echo '${SUDO_PASS}' | sudo -S systemctl status filebeat --no-pager
ENDSSH

# Check status
echo ""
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

# Deploy Filebeat to all VMs
echo ""
echo "=========================================="
echo "Installing Filebeat on Application VMs..."
echo "=========================================="

# List of VMs to install Filebeat on
FILEBEAT_VMS=("192.168.56.11" "192.168.56.12" "192.168.56.13" "192.168.56.14" "192.168.56.15" "192.168.56.16")
VM_NAMES=("web1" "web2" "app" "lb" "backup" "cicd")

for i in "${!FILEBEAT_VMS[@]}"; do
  VM_IP="${FILEBEAT_VMS[$i]}"
  VM_NAME="${VM_NAMES[$i]}"
  
  echo ""
  echo "Installing Filebeat on ${VM_NAME} (${VM_IP})..."
  
  ssh -o StrictHostKeyChecking=no devops@${VM_IP} "SUDO_PASS='${SUDO_PASS}' VM_NAME='${VM_NAME}' bash -s" << 'ENDSSH'
# Check if Filebeat is already installed
if ! command -v filebeat &> /dev/null; then
  echo "Installing Filebeat..."
  
  # Download GPG key
  wget -qO /tmp/elastic-key.asc https://artifacts.elastic.co/GPG-KEY-elasticsearch
  
  # Add key using sudo with password
  echo ${SUDO_PASS} | sudo -S mkdir -p /usr/share/keyrings
  echo ${SUDO_PASS} | sudo -S sh -c 'cat /tmp/elastic-key.asc > /usr/share/keyrings/elastic.asc'
  rm /tmp/elastic-key.asc
  
  # Add Elastic repository
  echo ${SUDO_PASS} | sudo -S sh -c 'echo "deb [signed-by=/usr/share/keyrings/elastic.asc] https://artifacts.elastic.co/packages/8.x/apt stable main" > /etc/apt/sources.list.d/elastic-8.x.list'
  
  # Update package list
  echo ${SUDO_PASS} | sudo -S apt update
  
  # Install Filebeat
  echo ${SUDO_PASS} | sudo -S DEBIAN_FRONTEND=noninteractive apt install -y filebeat
else
  echo "Filebeat already installed on ${VM_NAME}"
fi

# Configure Filebeat
echo "Configuring Filebeat on $VM_NAME..."
cat > /tmp/filebeat.yml << CONFIG
filebeat.inputs:
  - type: log
    enabled: true
    paths:
      - /var/log/syslog
      - /var/log/auth.log
      - /var/log/*.log
    fields:
      log_type: syslog
      host_role: $VM_NAME
      env: production

output.logstash:
  hosts: ["192.168.56.17:5044"]

logging.level: info
logging.to_files: true
logging.files:
  path: /var/log/filebeat
  name: filebeat
  keepfiles: 7
  permissions: 0644
CONFIG

# Copy to system location and fix ownership
echo $SUDO_PASS | sudo -S cp /tmp/filebeat.yml /etc/filebeat/filebeat.yml
echo $SUDO_PASS | sudo -S chown root:root /etc/filebeat/filebeat.yml
echo $SUDO_PASS | sudo -S chmod 644 /etc/filebeat/filebeat.yml
rm /tmp/filebeat.yml

# Enable and start Filebeat
echo $SUDO_PASS | sudo -S systemctl enable filebeat
echo $SUDO_PASS | sudo -S systemctl restart filebeat

# Check status
if echo $SUDO_PASS | sudo -S systemctl is-active --quiet filebeat; then
  echo "✓ Filebeat running on $VM_NAME"
else
  echo "✗ Filebeat failed to start on $VM_NAME"
  echo $SUDO_PASS | sudo -S systemctl status filebeat --no-pager
fi
ENDSSH

done

echo ""
echo "=========================================="
echo "✓ ELK stack and Filebeat deployed successfully!"
echo "=========================================="
echo ""
echo "Test logging with:"
echo "  ssh devops@192.168.56.11 'logger -p user.err \"TEST ERROR from web1\"'"
echo "  sleep 10"
echo "  curl 'http://192.168.56.17:9200/filebeat-*/_search?q=ERROR&pretty'"