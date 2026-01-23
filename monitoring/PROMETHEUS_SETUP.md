# Prometheus Setup - Permanent Configuration

## Current Configuration

- **Prometheus Port**: `9092` (http://localhost:9092)
- **Network Mode**: `host` (required to access minikube at 192.168.58.2)
- **Container Name**: `prometheus-working`
- **Management Script**: `./scripts/manage_prometheus.sh`

## Quick Start

```bash
# Check status
./scripts/manage_prometheus.sh status

# Start Prometheus
./scripts/manage_prometheus.sh start

# Update Kubernetes token (after minikube restart)
./scripts/manage_prometheus.sh update-token

# View logs
./scripts/manage_prometheus.sh logs
```

## Why Port 9092?

Port 9090 has conflicts with ghost Docker processes that require system reboot to clear. Using 9092 permanently avoids this issue.

## After Reboot

After a system reboot, the stuck containers will be cleared. You can then:

### Option 1: Keep using 9092 (recommended - no changes needed)
```bash
cd /home/orvet/dev/sherlock-logs/monitoring
docker-compose up -d prometheus
# Access at http://localhost:9092
```

### Option 2: Switch back to 9090 (requires editing docker-compose.yml)
1. Edit docker-compose.yml and change:
   ```yaml
   - '--web.listen-address=0.0.0.0:9092'
   ```
   to:
   ```yaml
   - '--web.listen-address=0.0.0.0:9090'
   ```

2. Restart:
   ```bash
   docker-compose down -v
   docker-compose up -d prometheus
   # Access at http://localhost:9090
   ```

## Important Notes

1. **Kubernetes Token**: Regenerate after minikube restart:
   ```bash
   kubectl create token prometheus -n monitoring --duration=87600h > /home/orvet/dev/sherlock-logs/monitoring/prometheus/k8s-token.txt
   docker-compose restart prometheus
   ```

2. **Kubernetes Prometheus**: We removed the Kubernetes prometheus deployment to avoid conflicts. Docker Compose prometheus is the primary instance.

3. **Alertmanager**: Uses `localhost:9093` since both run with `network_mode: host`

## Troubleshooting

### KubernetesAPIDown Alert
If the alert fires after minikube restart:
```bash
# 1. Get new token
kubectl create token prometheus -n monitoring --duration=87600h > prometheus/k8s-token.txt

# 2. Restart prometheus
docker-compose restart prometheus

# 3. Check target health
curl -s http://localhost:9092/api/v1/targets | grep kubernetes-apiserver -A20
```

### Port Already in Use
If you get "address already in use" errors:
```bash
# Check what's using the port
sudo lsof -i :9092

# If it's a ghost container, reboot the system to clear it
sudo reboot
```
