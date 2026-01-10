# Prometheus Alerting Configuration

This directory contains all alert rules for the Kubernetes cluster monitoring system.

## Alert Coverage

### Node Alerts ([prometheus-rules.yaml](prometheus-rules.yaml) - node-alerts.yml)
- **NodeHighCPU**: CPU usage > 80% for 5 minutes
- **NodeLowDiskSpace**: Disk space < 20% for 5 minutes
- **NodeHighMemory**: Memory usage > 90% for 5 minutes

### Pod & Container Alerts ([prometheus-rules.yaml](prometheus-rules.yaml) - pod-alerts.yml)
- **PodRestartingFrequently**: >3 restarts in 15 minutes
- **ContainerMemoryLimit**: Memory usage > 80% of limit
- **PodPendingTooLong**: Pod pending for > 5 minutes

### Cluster Alerts ([prometheus-rules.yaml](prometheus-rules.yaml) - cluster-alerts.yml)
- **KubernetesAPIDown**: API server unreachable for 2 minutes

### Logging System Alerts ([prometheus-rules.yaml](prometheus-rules.yaml) - logging-alerts.yml)
- **ElasticsearchClusterUnhealthy**: Cluster status yellow/red for 5 minutes
- **FluentBitOutputErrors**: Output errors detected for 5 minutes

## Notification Channels

Alerts are sent via:
- ✉️ **Email** (Gmail SMTP)
- 💬 **Discord** (Webhook)

### Setup Notifications

**Option 1: Automated Script (Recommended)**

```bash
./scripts/configure_alertmanager_credentials.sh
```

The script will prompt for:
1. Your email address
2. Gmail App Password
3. Discord Webhook URL (optional)

**Option 2: Manual Secret Creation**

```bash
kubectl create secret generic alertmanager-credentials \
  --from-literal=alert-email="your-email@gmail.com" \
  --from-literal=alert-smtp-password="your-16-char-app-password" \
  --from-literal=discord-webhook-url="https://discord.com/api/webhooks/YOUR_WEBHOOK" \
  --namespace=monitoring
```

### Gmail App Password Setup

1. Go to [Google App Passwords](https://myaccount.google.com/apppasswords)
2. Select "Mail" as the app
3. Generate password (16 characters)
4. Copy and use in the script or secret

### Discord Webhook Setup

1. Open Discord Server Settings
2. Go to Integrations → Webhooks
3. Click "New Webhook"
4. Copy webhook URL
5. Use in the script or secret

## Deployment

### Initial Setup

```bash
# Deploy alert rules
kubectl apply -f kubernetes/monitoring/alerts/prometheus-rules.yaml

# Deploy Alertmanager
kubectl apply -f kubernetes/monitoring/alertmanager.yaml

# Deploy Elasticsearch exporter (for ES health monitoring)
kubectl apply -f kubernetes/logging/elasticsearch-exporter.yaml

# Update Prometheus (if not already configured)
kubectl apply -f kubernetes/monitoring/prometheus.yaml

# Restart Prometheus to load rules
kubectl rollout restart deployment -n monitoring prometheus
```

### Verify Alerts Loaded

```bash
# Check Prometheus rules
kubectl port-forward -n monitoring svc/prometheus 9090:9090
curl http://localhost:9090/api/v1/rules | jq '.data.groups[].name'

# Check Alertmanager
kubectl port-forward -n monitoring svc/alertmanager 9093:9093
curl http://localhost:9093/api/v2/status | jq

# View active alerts
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | {alert: .labels.alertname, state: .state}'
```

## Testing Alerts

### Test Node CPU Alert (65)

```bash
kubectl run stress-cpu --image=polinux/stress --restart=Never -- \
  stress-ng --cpu 8 --timeout 360s

# Monitor
kubectl top node
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="NodeHighCPU")'

# Cleanup
kubectl delete pod stress-cpu
```

### Test Node Disk Alert (66)

```bash
minikube ssh
fallocate -l 10G /tmp/large_file.img
df -h /
# Wait 5 minutes, then cleanup
rm /tmp/large_file.img
exit
```

### Test Node Memory Alert (67)

```bash
kubectl run stress-memory --image=polinux/stress --restart=Never -- \
  stress-ng --vm 2 --vm-bytes 4G --timeout 360s

kubectl top node
# Cleanup
kubectl delete pod stress-memory
```

### Test Pod Restart Alert (68)

```bash
kubectl run crasher --image=alpine --restart=Always -- sh -c "sleep 10; exit 1"
watch kubectl get pod crasher
# Wait for >3 restarts, then cleanup
kubectl delete pod crasher
```

### Test Container Memory Alert (69)

```bash
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: memory-limit-test
spec:
  containers:
  - name: stress
    image: polinux/stress
    command: ["stress-ng", "--vm", "1", "--vm-bytes", "450M", "--timeout", "360s"]
    resources:
      limits:
        memory: "512Mi"
EOF

kubectl top pod memory-limit-test
# Cleanup
kubectl delete pod memory-limit-test
```

### Test Pod Pending Alert (70)

```bash
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: insufficient-resources
spec:
  containers:
  - name: app
    image: nginx
    resources:
      requests:
        memory: "100Gi"
EOF

kubectl get pod insufficient-resources
kubectl describe pod insufficient-resources
# Cleanup
kubectl delete pod insufficient-resources
```

### Test Elasticsearch Health Alert (72)

```bash
# Check current status
kubectl exec -n logging elasticsearch-0 -- \
  curl -s localhost:9200/_cluster/health | jq '.status'

# Simulate unhealthy (for multi-node cluster)
kubectl scale statefulset -n logging elasticsearch --replicas=0
sleep 60
kubectl scale statefulset -n logging elasticsearch --replicas=1
```

### Test Fluent Bit Error Alert (73)

```bash
# Check current metrics
kubectl port-forward -n logging daemonset/fluent-bit 2020:2020
curl http://localhost:2020/api/v1/metrics/prometheus | grep fluentbit_output

# Simulate errors by misconfiguring ES host
kubectl edit configmap -n logging fluent-bit-config
# Change Host to invalid value, save, then:
kubectl rollout restart daemonset -n logging fluent-bit

# Check logs for errors
kubectl logs -n logging -l app=fluent-bit --tail=50
```

## Alertmanager Configuration

### Alert Routing

Alerts are grouped by:
- `alertname`
- `namespace`
- `pod`

**Timing:**
- `group_wait: 30s` - Wait before sending first alert
- `group_interval: 5m` - Wait before sending more from same group
- `repeat_interval: 4h` - Don't repeat same alert within 4 hours

**Severity Routing:**
- `critical` → critical-alerts receiver
- `warning` → warning-alerts receiver
- `default` → All alerts to default receiver

### Inhibition Rules

Critical alerts suppress related warnings:
```yaml
- source_match:
    severity: 'critical'
  target_match:
    severity: 'warning'
  equal: ['alertname', 'namespace', 'pod']
```

## Monitoring Alert Status

### Prometheus UI

```bash
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Open: http://localhost:9090/alerts
```

### Alertmanager UI

```bash
kubectl port-forward -n monitoring svc/alertmanager 9093:9093
# Open: http://localhost:9093
```

### CLI Queries

```bash
# List all alert rules
curl -s http://localhost:9090/api/v1/rules | jq '.data.groups[] | {name: .name, rules: [.rules[].alert]}'

# Check firing alerts
curl -s http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.state=="firing")'

# Check pending alerts
curl -s http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.state=="pending")'

# Alertmanager status
curl -s http://localhost:9093/api/v2/status | jq

# Active alerts in Alertmanager
curl -s http://localhost:9093/api/v2/alerts | jq '.[] | {alertname: .labels.alertname, state: .status.state}'
```

## Troubleshooting

### Alerts Not Loading

```bash
# Check if ConfigMap exists
kubectl get configmap -n monitoring prometheus-alert-rules

# Check if volume mounted correctly
kubectl describe deployment -n monitoring prometheus | grep -A 10 "Volumes:"

# Check Prometheus logs
kubectl logs -n monitoring deployment/prometheus --tail=50 | grep -i "error\|rule"

# Reload Prometheus
kubectl exec -n monitoring deployment/prometheus -- killall -HUP prometheus
```

### Alertmanager Not Receiving Alerts

```bash
# Check Prometheus config
kubectl get configmap -n monitoring prometheus-config -o yaml | grep -A 5 "alertmanager"

# Test Alertmanager connectivity from Prometheus
kubectl exec -n monitoring deployment/prometheus -- \
  wget -qO- http://alertmanager:9093/-/healthy

# Check Alertmanager logs
kubectl logs -n monitoring deployment/alertmanager --tail=50
```

### Metrics Not Available

```bash
# Check Elasticsearch exporter
kubectl get pods -n logging -l app=elasticsearch-exporter
kubectl logs -n logging deployment/elasticsearch-exporter

# Check Fluent Bit metrics
kubectl port-forward -n logging daemonset/fluent-bit 2020:2020
curl http://localhost:2020/api/v1/metrics/prometheus

# Verify Prometheus scraping
curl 'http://localhost:9090/api/v1/targets' | jq '.data.activeTargets[] | {job: .labels.job, health: .health}'
```

## Alert Customization

### Modify Thresholds

Edit [prometheus-rules.yaml](prometheus-rules.yaml):

```bash
kubectl edit configmap -n monitoring prometheus-alert-rules

# Example: Change CPU threshold from 80% to 70%
# expr: 100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 70

# Reload Prometheus
kubectl rollout restart deployment -n monitoring prometheus
```

### Add New Receivers

Edit [alertmanager.yaml](../alertmanager.yaml):

```bash
kubectl edit configmap -n monitoring alertmanager-config

# Add Slack, email, PagerDuty, etc.
# See: https://prometheus.io/docs/alerting/latest/configuration/

# Reload Alertmanager
kubectl rollout restart deployment -n monitoring alertmanager
```

## Related Documentation

- [answers.md](../../answers.md) - Sections 64-73 for detailed explanations
- [MONITORING.md](../../MONITORING.md) - Complete monitoring setup guide
- [Prometheus Alerting Docs](https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/)
- [Alertmanager Configuration](https://prometheus.io/docs/alerting/latest/configuration/)
