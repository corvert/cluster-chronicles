# Automation Alchemy - Monitoring & Logging Setup

## Quick Start

### 1. Deploy New Monitoring VM
```bash
vagrant up monitoring
```

### 2. Deploy Monitoring Stack
```bash
./scripts/deploy_monitoring.sh
```

### 3. Deploy Logging Stack
```bash
./scripts/deploy_logging.sh
```

### 4. Deploy Exporters to All VMs
```bash
./scripts/deploy_exporters.sh
```

### 5. Setup Kubernetes (Optional)
```bash
./scripts/setup_kubernetes.sh
```

## Access URLs

**Prometheus:** http://192.168.56.17:9090 or http://localhost:9091  
**Grafana:** http://192.168.56.17:3000 or http://localhost:3000 (admin/admin)  
**Alertmanager:** http://192.168.56.17:9093  
**Kibana:** http://192.168.56.17:5601 or http://localhost:5601  
**Elasticsearch:** http://192.168.56.17:9200  

## Architecture

### Monitoring Components
- **Prometheus:** Metrics collection and storage
- **Grafana:** Visualization dashboards
- **Alertmanager:** Alert routing and notification
- **Node Exporter:** VM metrics (CPU, memory, disk)
- **cAdvisor:** Container metrics
- **Backend /prometheus endpoint:** Application metrics

### Logging Components
- **Elasticsearch:** Log storage and indexing
- **Logstash:** Log processing pipeline
- **Kibana:** Log visualization
- **Filebeat:** Log shipping from all VMs

### Kubernetes (Minikube)
- Backend deployment (1 replica)
- Frontend deployment (2 replicas)
- Ingress controller
- Prometheus & Grafana in monitoring namespace
- Persistent volumes for Jenkins and backups

## Metrics Exposed

### Backend API
- Request count by endpoint and status
- Request duration by endpoint
- Active requests
- CPU/Memory/Disk usage gauges
- Error count by endpoint

Access: http://192.168.56.11:5000/prometheus

### Dashboards
- **VM Performance:** CPU, Memory, Disk for all VMs
- **Container Metrics:** Docker container resources
- **Load Balancer:** Request rates, errors, upstream distribution
- **Application:** API response times, error rates
- **Backup:** Backup status and disk usage
- **Jenkins:** Build times, failure rates

## Alerts Configured

### Infrastructure
- High CPU usage (>80% for 5min)
- High memory usage (>90% for 5min)
- Low disk space (<20%)
- VM unreachable

### Containers
- Container high CPU/memory
- Frequent container restarts
- Backend/Frontend down

### Backups
- Backup disk full
- Backup failure

## CI/CD Integration

### Jenkinsfile Updates
- Added vulnerability scanning with Trivy
- Kubernetes deployment support (DEPLOY_K8S=true)
- Image scanning for HIGH/CRITICAL vulnerabilities
- K8s manifest deployment
- Rolling updates with kubectl

### Enable K8s Deployment
Set Jenkins parameter: `DEPLOY_K8S=true`

## Configuration Files

```
monitoring/
├── docker-compose.yml          # All monitoring services
├── prometheus/
│   ├── prometheus.yml          # Scrape configs
│   └── alerts/                 # Alert rules
│       ├── infrastructure.yml
│       ├── containers.yml
│       └── backup.yml
├── alertmanager/
│   └── alertmanager.yml        # Email notifications
└── grafana/
    ├── provisioning/           # Auto-provisioning
    └── dashboards/             # Dashboard JSONs

logging/
├── logstash/
│   ├── pipeline/
│   │   └── logstash.conf       # Log parsing
│   └── config/
│       └── logstash.yml
└── filebeat/
    └── filebeat.yml            # Beats configuration

kubernetes/
├── backend/
│   └── deployment.yaml         # Backend deploy + service
├── frontend/
│   └── deployment.yaml         # Frontend deploy + service
├── ingress/
│   └── ingress.yaml            # Ingress controller
├── storage/
│   └── persistent-volumes.yaml # PV/PVC
└── monitoring/
    ├── namespace.yaml
    ├── prometheus.yaml
    └── grafana.yaml
```

## Troubleshooting

### Check Monitoring Stack
```bash
ssh devops@192.168.56.17
cd /opt/monitoring
docker-compose ps
docker-compose logs -f prometheus
```

### Check Exporters
```bash
# Node Exporter
curl http://192.168.56.11:9100/metrics

# cAdvisor
curl http://192.168.56.11:8080/metrics

# Backend metrics
curl http://192.168.56.11:5000/prometheus
```

### Check Filebeat
```bash
ssh devops@192.168.56.11
sudo systemctl status filebeat
sudo journalctl -u filebeat -f
```

### Kubernetes
```bash
kubectl get pods --all-namespaces
kubectl logs -f deployment/backend
kubectl describe pod <pod-name>
minikube dashboard
```

## Email Alerts Setup

The alertmanager configuration is now managed via environment variables:

1. Set up credentials in `.env`:
   ```bash
   ALERT_EMAIL="your-email@gmail.com"
   ALERT_SMTP_PASSWORD="your-gmail-app-password"
   ```

2. Generate the config:
   ```bash
   ./scripts/generate_alertmanager_config.sh
   ```

3. Deploy:
   ```bash
   ./scripts/deploy_monitoring.sh
   ```

For Gmail, generate app password at: https://myaccount.google.com/apppasswords

## Kubernetes Access

After running `./scripts/setup_kubernetes.sh`, you'll get access information:

### Access Your Services

1. **Frontend Application:**
   ```bash
   # Get Minikube IP
   minikube ip
   
   # Access frontend (use the NodePort from ingress-nginx-controller)
   curl http://$(minikube ip):31431
   ```

2. **Backend API:**
   ```bash
   # Port-forward to access backend directly
   kubectl port-forward service/backend 5000:5000
   # Then access: http://localhost:5000
   ```

3. **Grafana Dashboard:**
   ```bash
   # Access via NodePort (30300)
   minikube ip  # Get IP, e.g., 172.17.0.2
   # Open: http://172.17.0.2:30300
   # Login: admin/admin
   ```

4. **Prometheus:**
   ```bash
   # Port-forward to access Prometheus
   kubectl port-forward -n monitoring service/prometheus 9090:9090
   # Open: http://localhost:9090
   ```

5. **Kubernetes Dashboard:**
   ```bash
   minikube dashboard
   # Opens dashboard in your browser
   ```

### Using Domain Names (Optional)

Add to `/etc/hosts`:
```bash
echo "$(minikube ip) automation-alchemy.local" | sudo tee -a /etc/hosts
```

Then access:
- Frontend: http://automation-alchemy.local:31431
- Grafana: http://automation-alchemy.local:30300

### Common Commands

```bash
# Check all pods
kubectl get pods --all-namespaces

# Check services
kubectl get svc --all-namespaces

# View logs
kubectl logs -n monitoring deployment/prometheus
kubectl logs deployment/backend

# Describe resources
kubectl describe pod <pod-name>

# Scale deployments
kubectl scale deployment frontend --replicas=3

# Restart deployment
kubectl rollout restart deployment/backend

# Access services via tunnel (runs in background)
minikube tunnel

# SSH into minikube node
minikube ssh
```

### Port Forwarding Examples

```bash
# Backend
kubectl port-forward service/backend 5000:5000

# Frontend
kubectl port-forward service/frontend 8080:8080

# Prometheus
kubectl port-forward -n monitoring service/prometheus 9090:9090

# Grafana
kubectl port-forward -n monitoring service/grafana 3000:3000
```

### Check Container Status

Your output shows:
- ✅ **backend & frontend**: Running and accessible via ClusterIP
- ✅ **ingress-nginx**: Running on NodePort (80:31431, 443:32382)
- ⏳ **Grafana & Prometheus**: ContainerCreating (will be ready soon)

Wait for all pods to be Running:
```bash
watch kubectl get pods --all-namespaces
```
