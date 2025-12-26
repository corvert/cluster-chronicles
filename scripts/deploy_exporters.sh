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
echo "Deploying Exporters to All VMs"
echo "=========================================="

VMS=("192.168.56.11" "192.168.56.12" "192.168.56.13" "192.168.56.14" "192.168.56.15" "192.168.56.16")
VM_NAMES=("app" "web1" "web2" "lb" "backup" "cicd")

for i in "${!VMS[@]}"; do
  VM_IP="${VMS[$i]}"
  VM_NAME="${VM_NAMES[$i]}"
  
  # Use consistent port 8090 for cAdvisor on all servers
  CADVISOR_PORT="8090"
  
  echo ""
  echo "Deploying exporters to ${VM_NAME} (${VM_IP})..."
  echo "  cAdvisor will use port: ${CADVISOR_PORT}"
  
  # Create a script to run on remote host
  cat > /tmp/install_exporters_${VM_NAME}.sh << SCRIPT_EOF
#!/bin/bash
PASSWORD="\$1"
CADVISOR_PORT="${CADVISOR_PORT}"

# Install Node Exporter
if ! command -v node_exporter &> /dev/null; then
  echo "Installing Node Exporter..."
  wget -q https://github.com/prometheus/node_exporter/releases/download/v1.7.0/node_exporter-1.7.0.linux-amd64.tar.gz
  tar xzf node_exporter-1.7.0.linux-amd64.tar.gz
  printf '%s\n' "\$PASSWORD" | sudo -S mv node_exporter-1.7.0.linux-amd64/node_exporter /usr/local/bin/
  rm -rf node_exporter-1.7.0.linux-amd64*
  
  # Create systemd service
  printf '%s\n' "\$PASSWORD" | sudo -S tee /etc/systemd/system/node_exporter.service > /dev/null << 'EOF'
[Unit]
Description=Node Exporter
After=network.target

[Service]
Type=simple
User=nobody
ExecStart=/usr/local/bin/node_exporter
Restart=always

[Install]
WantedBy=multi-user.target
EOF
  
  printf '%s\n' "\$PASSWORD" | sudo -S systemctl daemon-reload
  printf '%s\n' "\$PASSWORD" | sudo -S systemctl enable node_exporter
  printf '%s\n' "\$PASSWORD" | sudo -S systemctl start node_exporter
  
  # Allow Prometheus to scrape
  printf '%s\n' "\$PASSWORD" | sudo -S ufw allow from 192.168.56.17 to any port 9100 proto tcp comment 'Prometheus Node Exporter'
  printf '%s\n' "\$PASSWORD" | sudo -S ufw reload
  
  echo "✓ Node Exporter installed and started"
else
  echo "✓ Node Exporter already installed"
fi

# Install cAdvisor for Docker hosts
if command -v docker &> /dev/null; then
  echo "Installing cAdvisor on port \${CADVISOR_PORT}..."
  docker rm -f cadvisor 2>/dev/null || true
  docker run -d \
    --name=cadvisor \
    --restart=always \
    --volume=/:/rootfs:ro \
    --volume=/var/run:/var/run:ro \
    --volume=/sys:/sys:ro \
    --volume=/var/lib/docker/:/var/lib/docker:ro \
    --volume=/dev/disk/:/dev/disk:ro \
    --publish=\${CADVISOR_PORT}:8080 \
    --privileged \
    --device=/dev/kmsg \
    gcr.io/cadvisor/cadvisor:latest
  
  # Allow Prometheus to scrape
  printf '%s\n' "\$PASSWORD" | sudo -S ufw allow from 192.168.56.17 to any port \${CADVISOR_PORT} proto tcp comment 'Prometheus cAdvisor'
  printf '%s\n' "\$PASSWORD" | sudo -S ufw reload
  
  echo "✓ cAdvisor installed and started on port \${CADVISOR_PORT}"
fi

# Install Filebeat
if ! command -v filebeat &> /dev/null; then
  echo "Installing Filebeat..."
  wget -qO - https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo apt-key add - 2>/dev/null
  echo "deb https://artifacts.elastic.co/packages/8.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-8.x.list > /dev/null
  printf '%s\n' "\$PASSWORD" | sudo -S apt-get update -qq
  printf '%s\n' "\$PASSWORD" | sudo -S apt-get install -y filebeat
  
  printf '%s\n' "\$PASSWORD" | sudo -S systemctl enable filebeat
  echo "✓ Filebeat installed (not started yet - configure first)"
else
  echo "✓ Filebeat already installed"
fi
SCRIPT_EOF

  # Copy and execute the script
  scp -o StrictHostKeyChecking=no /tmp/install_exporters_${VM_NAME}.sh devops@${VM_IP}:/tmp/
  ssh -o StrictHostKeyChecking=no devops@${VM_IP} "bash /tmp/install_exporters_${VM_NAME}.sh \"${SUDO_PASS}\" && rm /tmp/install_exporters_${VM_NAME}.sh"
  
  # Copy filebeat configuration
  echo "Copying Filebeat configuration to ${VM_NAME}..."
  scp -o StrictHostKeyChecking=no logging/filebeat/filebeat.yml devops@${VM_IP}:/tmp/
  ssh -o StrictHostKeyChecking=no devops@${VM_IP} "echo '${SUDO_PASS}' | sudo -S bash -c 'mv /tmp/filebeat.yml /etc/filebeat/filebeat.yml && chown root:root /etc/filebeat/filebeat.yml && chmod 600 /etc/filebeat/filebeat.yml && systemctl restart filebeat'"
  
  # Cleanup local temp script
  rm -f /tmp/install_exporters_${VM_NAME}.sh
  
  echo "✓ Exporters deployed to ${VM_NAME}"
done

echo ""
echo "=========================================="
echo "✓ All exporters deployed successfully!"
echo "=========================================="
echo "Node Exporter running on port 9100"
echo "cAdvisor running on port 8090"
echo "Filebeat sending logs to ${MONITORING_SERVER}:5044"
echo "Filebeat sending logs to ${MONITORING_SERVER}:5044"
