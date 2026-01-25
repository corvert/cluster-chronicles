# Cluster Cronicles 📜

**Complete Kubernetes-based DevOps infrastructure with monitoring, logging, alerting, and CI/CD**

A production-ready distributed web application infrastructure featuring both VM-based deployment (7 VMs) and Kubernetes orchestration (Minikube), with comprehensive observability, automated deployment pipelines, and security best practices.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Features](#features)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Kubernetes Deployment](#kubernetes-deployment)
- [Manual Deployment](#manual-deployment)
- [Access Points](#-access-points)
- [Monitoring & Alerting](#monitoring-alerting)
- [Logging & Dashboards](#logging-dashboards)
- [CI/CD Pipeline](#cicd-pipeline)
- [Security & RBAC](#security-rbac)
- [Backup & Restore](#backup-restore)
- [Horizontal Pod Autoscaling](#horizontal-pod-autoscaling)
- [Troubleshooting](#troubleshooting)
- [Project Structure](#project-structure)
- [Cleanup](#cleanup)
- [Support](#support)
- [Author](#author)

---
<a id="overview"></a>
## 🎯 Overview

This project implements a complete DevOps infrastructure that demonstrates:

- **Infrastructure as Code**: Vagrant + libvirt for VMs, Kubernetes manifests
- **Container Orchestration**: Kubernetes (Minikube) with service mesh
- **Containerization**: Docker with multi-container applications
- **Monitoring**: Prometheus + Grafana + Node Exporter + cAdvisor
- **Logging**: EFK Stack (Elasticsearch, Fluent Bit, Kibana) with custom dashboards
- **Alerting**: Alertmanager with email and Discord notifications
- **Load Balancing**: Nginx with adaptive weight distribution + Kubernetes Ingress
- **Auto-scaling**: Horizontal Pod Autoscaler (HPA) based on CPU/Memory
- **Security**: WireGuard VPN mesh, UFW firewall, Fail2Ban, RBAC, Network Policies
- **CI/CD**: Jenkins with pipeline-as-code and Kubernetes integration
- **Image Scanning**: Trivy integration for vulnerability scanning
- **Backup**: Automated weekly backups with restore capability
- **Persistent Storage**: PV/PVC for stateful applications

---
<a id="architecture"></a>
## 🏗️ Architecture

### Dual Deployment Options

#### Option 1: VM-Based Architecture (Traditional)

```
┌─────────────────────────────────────────────────────────────┐
│                    Load Balancer (LB)                        │
│              Nginx + Adaptive Controller                     │
│                  192.168.56.14 :80                          │
└─────────────────┬───────────────────────┬───────────────────┘
                  │                       │
        ┌─────────┴─────────┐   ┌────────┴─────────┐
        │   Web Server 1    │   │   Web Server 2   │
        │  Frontend (8080)  │   │  Frontend (8080) │
        │  192.168.56.12    │   │  192.168.56.13   │
        └─────────┬─────────┘   └────────┬─────────┘
                  │                      │
                  └──────────┬───────────┘
                             │
                    ┌────────┴─────────┐
                    │   App Server     │
                    │ Backend API 5000 │
                    │  192.168.56.11   │
                    └──────────────────┘

┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
│  Backup Server   │  │   CI/CD Server   │  │ Monitoring/Log   │
│  192.168.56.15   │  │  Jenkins  :8080  │  │  192.168.56.17   │
└──────────────────┘  │  192.168.56.16   │  │ Prometheus:9090  │
                      └──────────────────┘  │ Grafana   :3000  │
                                            │ Kibana    :5601  │
                                            │ Elastic   :9200  │
                                            └──────────────────┘

        WireGuard VPN Mesh: 10.0.0.0/24
```

#### Option 2: Kubernetes Architecture (Modern)

```
┌─────────────────────────────────────────────────────────────┐
│                    Minikube Cluster                          │
│  ┌────────────────────────────────────────────────────────┐ │
│  │              Ingress Controller (nginx)                 │ │
│  │                  automation-alchemy.local               │ │
│  └───────────┬────────────────────────┬───────────────────┘ │
│              │                        │                      │
│    ┌─────────┴─────────┐    ┌────────┴─────────┐          │
│    │  Frontend Service │    │  Backend Service │          │
│    │   ClusterIP:8080  │    │  ClusterIP:5000  │          │
│    └─────────┬─────────┘    └────────┬─────────┘          │
│              │                        │                      │
│    ┌─────────┴─────────┐    ┌────────┴─────────┐          │
│    │ Frontend Pods (2) │    │  Backend Pod (1) │          │
│    │  + HPA (2-5)      │    │                  │          │
│    └───────────────────┘    └──────────────────┘          │
│                                                              │
│  ┌────────────────────────────────────────────────────────┐ │
│  │         Monitoring Namespace                           │ │
│  │  Prometheus │ Grafana │ Alertmanager                  │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                              │
│  ┌────────────────────────────────────────────────────────┐ │
│  │           Logging Namespace                            │ │
│  │  Elasticsearch │ Fluent Bit DaemonSet │ Kibana        │ │
│  └────────────────────────────────────────────────────────┘ │
│                                                              │
│  ┌────────────────────────────────────────────────────────┐ │
│  │            CI/CD Namespace                             │ │
│  │  Jenkins │ Docker Registry                             │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

### VM Specifications

| VM | Hostname | IP | RAM | CPU | Purpose |
|----|----------|-----|-----|-----|---------|
| app | app | 192.168.56.11 | 2GB | 2 | Backend API |
| web1 | web1 | 192.168.56.12 | 1GB | 1 | Frontend server |
| web2 | web2 | 192.168.56.13 | 1GB | 1 | Frontend server |
| lb | lb | 192.168.56.14 | 1GB | 1 | Load balancer |
| backup | backup | 192.168.56.15 | 2GB | 1 | Backup storage |
| cicd | cicd | 192.168.56.16 | 2GB | 2 | Jenkins CI/CD |
| monitoring | monitoring | 192.168.56.17 | 4GB | 2 | Metrics & Logs |

---
<a id="features"></a>
## ✨ Features

### Infrastructure
- ✅ 7 VMs with automated provisioning (Vagrant + libvirt)
- ✅ Kubernetes cluster (Minikube) for container orchestration
- ✅ WireGuard VPN mesh network (10.0.0.0/24)
- ✅ UFW firewall with default-deny policy
- ✅ Fail2Ban intrusion prevention
- ✅ SSH key-only authentication
- ✅ Network policies for pod-to-pod isolation

### Application
- ✅ Python Flask backend API with custom Prometheus metrics
- ✅ Frontend web application with real-time metrics display
- ✅ Docker containerization with security scanning
- ✅ Nginx load balancer with health checks
- ✅ Adaptive weight distribution based on server metrics
- ✅ Kubernetes Ingress for external access

### Kubernetes Features
- ✅ Multi-replica deployments (Backend: 1, Frontend: 2)
- ✅ ClusterIP services for internal communication
- ✅ Ingress controller (nginx) for external access
- ✅ Horizontal Pod Autoscaler (HPA) - scales 2-5 pods based on CPU/Memory
- ✅ Persistent Volumes (PV) and Claims (PVC) for stateful data
- ✅ ConfigMaps and Secrets for configuration management
- ✅ Init containers for dependency management
- ✅ Readiness, Liveness, and Startup probes
- ✅ Resource requests and limits
- ✅ RBAC (Role-Based Access Control)
- ✅ Namespaces for logical separation (default, monitoring, logging, cicd)

### Monitoring & Observability
- ✅ Prometheus metrics collection with custom application metrics
- ✅ Grafana dashboards (VM, Container, Application, Kubernetes)
- ✅ Node Exporter for system metrics
- ✅ cAdvisor for container metrics
- ✅ Metrics Server for HPA
- ✅ EFK Stack centralized logging (Elasticsearch, Fluent Bit, Kibana)
- ✅ Custom Kibana dashboards:
  - Cluster Logs Dashboard
  - Application Logs Dashboard  
  - Pod and Container Logs Dashboard
- ✅ Alertmanager with email and Discord notifications
- ✅ 20+ alert rules (infrastructure, pods, containers, cluster)

### CI/CD
- ✅ Jenkins pipeline automation with Kubernetes integration
- ✅ Automated testing (Pylint, Flake8, Bandit, Safety)
- ✅ Trivy image vulnerability scanning
- ✅ Docker image building and pushing
- ✅ Multi-server deployment (VMs and Kubernetes)
- ✅ Automatic rollback on failure
- ✅ Blue-green and canary deployment strategies
- ✅ ServiceAccount with RBAC for Kubernetes access

### Security
- ✅ WireGuard encrypted mesh VPN
- ✅ UFW firewall with strict rules
- ✅ Fail2Ban intrusion detection
- ✅ SSH key authentication only
- ✅ Kubernetes RBAC policies
- ✅ Network policies for pod isolation
- ✅ Secrets management (not exposed in manifests)
- ✅ Image vulnerability scanning with Trivy
- ✅ Resource quotas and limits

### Backup & Recovery
- ✅ Automated weekly full backups
- ✅ 4-week retention policy
- ✅ One-command restore capability
- ✅ VM snapshot support
- ✅ Persistent volume backups

---
<a id="prerequisites"></a>
## 📦 Prerequisites

### Required Software

| Software | Version | Purpose |
|----------|---------|---------|
| Vagrant | 2.3+ | VM orchestration |
| libvirt | Latest | Virtualization provider |
| KVM/QEMU | Latest | Hypervisor |
| WireGuard | Latest | VPN mesh network |
| kubectl | 1.28+ | Kubernetes management |
| Minikube | Latest | Local Kubernetes cluster |
| Docker | Latest | Container runtime |

### System Requirements

- **OS**: Linux (tested on Ubuntu 24.04)
- **RAM**: 16GB minimum (24GB recommended for Kubernetes)
- **Disk**: 100GB free space (Kubernetes images + logs)
- **CPU**: 8+ cores recommended
- **Network**: Internet connection for downloads

### Installation

```bash
# Update package list
sudo apt update

# Install Vagrant and libvirt
sudo apt install -y vagrant vagrant-libvirt qemu-kvm libvirt-daemon-system

# Install WireGuard
sudo apt install -y wireguard wireguard-tools

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Install Docker (for image building)
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# Generate SSH key (if needed)
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

---
<a id="quick-start"></a>
## 🚀 Quick Start

### Step 1: Clone Repository

```bash
git clone https://gitea.kood.tech/orvetpriimagi/cluster-chronicles.git
cd cluster-chronicles
```

### Step 2: Configure Environment

```bash
# Copy example environment file
cp .env.example .env

# Edit with your details
nano .env
```

Required variables:
```bash
DEVOPS_SUDO_PASS='your-vm-password'              # VM sudo password
ALERT_EMAIL='your-email@gmail.com'                # Email for alerts
ALERT_SMTP_PASSWORD='your-gmail-app-password'     # Gmail app password
DISCORD_WEBHOOK_URL="https://discord.com/api/webhooks/..." # Discord alerts
```

**Gmail App Password**: [Generate here](https://support.google.com/accounts/answer/185833)

### Step 3: Generate Alertmanager Config

```bash
./scripts/generate_alertmanager_config.sh
```

### Step 4: Deploy Everything (VMs)

```bash
# One-command deployment (60-90 minutes)
./scripts/deploy_everything.sh
```

This will:
1. Generate WireGuard VPN configurations
2. Start all 7 VMs (app, web1, web2, lb, backup, cicd, monitoring)
3. Deploy backend and frontend containers
4. Configure backup system
5. Set up CI/CD pipeline
6. Run verification tests

### Step 5: Deploy Monitoring & Logging (Optional)

```bash
# Deploy monitoring stack (Prometheus + Grafana)
./scripts/deploy_monitoring.sh

# Deploy logging stack (EFK)
./scripts/deploy_logging.sh
```

### Step 6: Verify Deployment

```bash
# Check all VMs are running
vagrant status

# Test application
curl http://localhost:8080

# Check monitoring (if deployed)
curl http://192.168.56.17:9090/api/v1/targets

# Check logging (if deployed)
curl http://192.168.56.17:9200/_cluster/health
```

---
<a id="kubernetes-deployment"></a>
## ☸️ Kubernetes Deployment

### Step 1: Start Minikube

```bash
# Start Minikube with sufficient resources
minikube start --cpus=6 --memory=16384 --disk-size=50g --driver=kvm2

# Verify cluster is running
kubectl cluster-info
kubectl get nodes
```

### Step 2: Deploy Application to Kubernetes

```bash
# Deploy all components (backend, frontend, ingress, monitoring, logging)
./scripts/setup_kubernetes.sh
```

This script deploys:
- **Backend**: 1 replica with ClusterIP service
- **Frontend**: 2 replicas with ClusterIP service and HPA (2-5 pods)
- **Ingress**: nginx ingress controller for external access
- **Monitoring**: Prometheus, Grafana, Alertmanager in `monitoring` namespace
- **Logging**: Elasticsearch, Fluent Bit, Kibana in `logging` namespace
- **Storage**: Persistent volumes for stateful components

### Step 3: Access Kubernetes Services

```bash
# Get Minikube IP
minikube ip

# Access frontend (via Ingress NodePort)
curl http://$(minikube ip):31431

# Access Grafana dashboard
# Open: http://$(minikube ip):30300
# Login: admin/admin

# Access Kibana dashboard
# Open: http://$(minikube ip):30601

# Port-forward to access services locally
kubectl port-forward service/backend 5000:5000
kubectl port-forward -n monitoring service/prometheus 9090:9090
kubectl port-forward -n monitoring service/grafana 3000:3000
```

### Step 4: Configure Alertmanager for Kubernetes

```bash
# Set up email and Discord alerts
./scripts/configure_alertmanager_credentials.sh

# The script will prompt for:
# 1. Your email address
# 2. Gmail App Password
# 3. Discord Webhook URL (optional)
```

### Step 5: Verify Kubernetes Deployment

```bash
# Check all namespaces
kubectl get pods --all-namespaces

# Check services
kubectl get svc --all-namespaces

# Check ingress
kubectl get ingress

# Check HPA status
kubectl get hpa

# View logs
kubectl logs -l app=backend
kubectl logs -l app=frontend

# Check Prometheus targets
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Open: http://localhost:9090/targets
```

---
<a id="manual-deployment"></a>
## 🔧 Manual Deployment

If you prefer step-by-step deployment:

### 1. Generate VPN Configuration

```bash
./scripts/generate_wireguard.sh
```

### 2. Start VMs

```bash
# All VMs
vagrant up

# Individual VMs
vagrant up app web1 web2 lb backup cicd monitoring
```

### 3. Deploy Application

```bash
# Backend
./scripts/deploy_backend.sh

# Frontend to both web servers
./scripts/deploy_frontend.sh 192.168.56.12
./scripts/deploy_frontend.sh 192.168.56.13

# All at once
./scripts/deploy_all.sh
```

### 4. Configure Backup

```bash
./scripts/deploy_backup.sh
```

### 5. Set Up CI/CD

```bash
./scripts/deploy_cicd.sh
```

### 6. Deploy Monitoring

```bash
./scripts/deploy_monitoring.sh
```

### 7. Deploy Logging

```bash
./scripts/deploy_logging.sh
```

### 8. Kubernetes

```bash
# Deploy to Minikube
./scripts/setup_kubernetes.sh
```

---
<a id="access-points"></a>
## 🌐 Access Points

### Application

| Service | URL | Notes |
|---------|-----|-------|
| Load Balancer (VM) | http://localhost:8080 | Main application entry |
| Frontend (K8s) | http://$(minikube ip):31431 | Via Ingress |
| Backend API | http://192.168.56.11:5000 | Direct backend access |
| Web Server 1 | http://192.168.56.12:8080 | Direct frontend access |
| Web Server 2 | http://192.168.56.13:8080 | Direct frontend access |

### Monitoring & Logs

#### VM-Based Access

| Service | URL | Credentials |
|---------|-----|-------------|
| Grafana | http://192.168.56.17:3000 | admin/admin |
| Prometheus | http://192.168.56.17:9090 | None |
| Alertmanager | http://192.168.56.17:9093 | None |
| Kibana | http://192.168.56.17:5601 | None |
| Elasticsearch | http://192.168.56.17:9200 | None |

#### Kubernetes Access

| Service | Access Method | Credentials |
|---------|--------------|-------------|
| Grafana | http://$(minikube ip):30300 | admin/admin |
| Prometheus | Port-forward 9090 | None |
| Kibana | http://$(minikube ip):30601 | None |
| Elasticsearch | Port-forward 9200 | None |

### CI/CD

| Service | URL |
|---------|-----|
| Jenkins (VM) | http://localhost:8080/jenkins | 
| Jenkins (K8s) | http://$(minikube ip):30808/jenkins | 

### SSH Access

```bash
# Using Vagrant
vagrant ssh app        # Backend server
vagrant ssh web1       # Frontend server 1
vagrant ssh web2       # Frontend server 2
vagrant ssh lb         # Load balancer
vagrant ssh backup     # Backup server
vagrant ssh cicd       # CI/CD server
vagrant ssh monitoring # Monitoring server

# Direct SSH
ssh devops@192.168.56.11  # Backend
ssh devops@192.168.56.12  # Frontend 1
ssh devops@192.168.56.13  # Frontend 2
ssh devops@192.168.56.14  # Load balancer
ssh devops@192.168.56.15  # Backup
ssh devops@192.168.56.16  # CI/CD
ssh devops@192.168.56.17  # Monitoring

# Minikube SSH
minikube ssh
```

---
<a id="monitoring-alerting"></a>
## 📊 Monitoring & Alerting

### Dashboards

#### Grafana (VM-Based)
Access: http://192.168.56.17:3000 (admin/admin)

**Available Dashboards:**
1. **VM Performance**: CPU, memory, disk, network for all VMs
2. **Container Metrics**: Docker resource usage
3. **Load Balancer Stats**: Request distribution and health
4. **Application Performance**: API response times and errors
5. **Backup Status**: Backup health monitoring

#### Grafana (Kubernetes)
Access: http://$(minikube ip):30300 (admin/admin)

**Available Dashboards:**
1. **Kubernetes Cluster**: Node resources, pod status
2. **Pod Metrics**: CPU, memory, network per pod
3. **Application Performance**: Custom metrics from backend
4. **HPA Metrics**: Autoscaling behavior
5. **Ingress Traffic**: Request rates, errors

### Custom Application Metrics

The backend exposes Prometheus-compatible metrics at `/prometheus/metrics`:

```python
# Counter metrics
backend_requests_total{method="GET",endpoint="/metrics",status="200"}

# Histogram metrics
backend_request_duration_seconds{method="GET",endpoint="/metrics"}

# Gauge metrics
backend_cpu_usage_percent
backend_memory_usage_percent
backend_disk_usage_percent
```

### Alerts

Configured alerts (sent via email and Discord):

#### Infrastructure Alerts
- ⚠️ Node CPU > 80% for 5 minutes
- ⚠️ Node Memory > 90% for 5 minutes
- ⚠️ Node Disk < 20% available
- ⚠️ VM/Node unreachable

#### Container/Pod Alerts
- ⚠️ Pod restarts > 3 in 15 minutes
- ⚠️ Container memory > 80% of limit
- ⚠️ Pod in Pending state > 5 minutes
- ⚠️ Backend/Frontend down
- ⚠️ CrashLoopBackOff detected

#### Application Alerts
- ⚠️ High error rate (5xx errors)
- ⚠️ Slow response times (>2s)
- ⚠️ API server unreachable

#### Cluster Alerts (Kubernetes)
- ⚠️ Kubernetes API server down
- ⚠️ High pod eviction rate
- ⚠️ Insufficient cluster resources

#### Monitoring System Alerts
- ⚠️ Elasticsearch cluster status yellow/red
- ⚠️ Fluent Bit log collection errors
- ⚠️ Prometheus scrape failures

#### Backup Alerts
- ⚠️ Backup failure
- ⚠️ Backup disk full

### Testing Alerts

#### VM-Based Testing

```bash
# Trigger CPU alert
ssh devops@192.168.56.11 "stress-ng --cpu 4 --timeout 360s"

# Trigger memory alert
ssh devops@192.168.56.11 "stress-ng --vm 2 --vm-bytes 90% --timeout 360s"

# Trigger disk alert
ssh devops@192.168.56.11 "fallocate -l 10G /tmp/large_file.img"

# View active alerts
curl http://192.168.56.17:9093/api/v2/alerts | jq
```

#### Kubernetes Testing

```bash
# Trigger pod restart alert
kubectl run test-pod --image=alpine --restart=Always -- /bin/sh -c "sleep 10; exit 1"

# Trigger memory limit alert
kubectl run memory-test --image=polinux/stress --restart=Never -- stress --vm 1 --vm-bytes 450M --timeout 360s

# Trigger pending pod alert (insufficient resources)
kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: resource-test
spec:
  containers:
  - name: test
    image: nginx
    resources:
      requests:
        memory: "100Gi"
        cpu: "100"
EOF

# View alerts in Prometheus
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Open: http://localhost:9090/alerts
```

---
<a id="logging-dashboards"></a>
## 📋 Logging & Dashboards

### EFK Stack (Elasticsearch + Fluent Bit + Kibana)

#### VM-Based Logging
- **Elasticsearch**: http://192.168.56.17:9200
- **Kibana**: http://192.168.56.17:5601

#### Kubernetes Logging
- **Elasticsearch**: Port-forward 9200
- **Kibana**: http://$(minikube ip):30601

### Kibana Dashboards

Three pre-configured dashboards available:

#### 1. Cluster Logs Dashboard
- System-wide logs from all nodes
- Severity filtering (INFO, WARNING, ERROR)
- Log volume over time
- Top log sources

#### 2. Application Logs Dashboard
- Backend and Frontend application logs
- API request/response logs
- Error tracking
- Performance metrics

#### 3. Pod and Container Logs Dashboard
- Individual pod logs
- Container stdout/stderr
- Pod lifecycle events
- Resource usage correlation

### Log Search Examples

```bash
# Search for errors
message: "error" AND severity: "ERROR"

# Filter by namespace
kubernetes.namespace_name: "default"

# Filter by pod
kubernetes.pod_name: "backend-*"

# Filter by container
kubernetes.container_name: "backend"

# Time range
@timestamp: [now-1h TO now]

# Combined search
kubernetes.namespace_name: "default" AND severity: "ERROR" AND @timestamp: [now-1h TO now]
```

### Accessing Logs via kubectl

```bash
# View pod logs
kubectl logs <pod-name>

# Follow logs in real-time
kubectl logs -f <pod-name>

# Logs from specific container
kubectl logs <pod-name> -c <container-name>

# Previous container logs (after crash)
kubectl logs <pod-name> --previous

# All pods with label
kubectl logs -l app=backend --all-containers=true

# Logs from specific namespace
kubectl logs -n monitoring <pod-name>
```

---
<a id="cicd-pipeline"></a>
## 🔄 CI/CD Pipeline

### Initial Setup (VM-Based)

1. **Access Jenkins**
   ```bash
   # Open browser
   http://localhost:9090
   
   # Get initial password
   vagrant ssh cicd -c "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
   ```

2. **Install Plugins**
   - Select "Install suggested plugins"
   - Additional plugins: Docker Pipeline, Kubernetes, Blue Ocean
   - Wait for installation to complete

3. **Create Admin User**
   - Username: admin
   - Password: <your-password>
   - Email: <your-email>

4. **Configure Credentials**
   - Navigate to: Manage Jenkins → Credentials
   - Add SSH key for server access
   - Add Git credentials (if using private repo)
   - Add Kubernetes token (for K8s deployment)

### Kubernetes CI/CD Setup

```bash
# Create Jenkins namespace and service account
kubectl create namespace cicd
kubectl create serviceaccount jenkins -n cicd

# Grant cluster-admin role (for demo purposes)
kubectl create clusterrolebinding jenkins-admin \
  --clusterrole=cluster-admin \
  --serviceaccount=cicd:jenkins

# Get service account token
kubectl create token jenkins -n cicd --duration=87600h

# Add token to Jenkins credentials as 'kubernetes-token'
```

### Create Pipeline Job

1. Click "New Item"
2. Name: `sherlock-logs-pipeline`
3. Type: "Pipeline"
4. Configure:
   - **Build Triggers**: Poll SCM
   - **Schedule**: `H/2 * * * *` (every 2 minutes)
   - **Pipeline Definition**: Pipeline script from SCM
   - **SCM**: Git
   - **Repository URL**: Your Git repository
   - **Script Path**: `cicd/Jenkinsfile`
   - **Environment Variable**: `DEPLOY_K8S=true` (for K8s deployment)
5. Save

### Pipeline Features

The pipeline automatically:
1. ✅ Checks out code from Git
2. ✅ Updates version files with build number
3. ✅ Runs code quality analysis (Pylint, Flake8)
4. ✅ Performs security scans (Bandit, Safety)
5. ✅ Scans Docker images with Trivy
6. ✅ Builds Docker images
7. ✅ Runs tests
8. ✅ Deploys to VMs or Kubernetes (based on flag)
9. ✅ Verifies deployment health
10. ✅ Rolls back on failure

### Deployment Strategies

#### VM Deployment
```groovy
stage('Deploy to VMs') {
    when { expression { env.DEPLOY_K8S == 'false' } }
    steps {
        sh './scripts/deploy_all.sh'
    }
}
```

#### Kubernetes Deployment
```groovy
stage('Deploy to Kubernetes') {
    when { expression { env.DEPLOY_K8S == 'true' } }
    steps {
        sh 'kubectl apply -f kubernetes/backend/'
        sh 'kubectl apply -f kubernetes/frontend/'
        sh 'kubectl rollout status deployment/backend'
        sh 'kubectl rollout status deployment/frontend'
    }
}
```

### Rolling Updates and Rollbacks

#### Update Deployment
```bash
# Update image version
kubectl set image deployment/backend backend=backend:v2.0

# Watch rollout status
kubectl rollout status deployment/backend

# Check rollout history
kubectl rollout history deployment/backend
```

#### Rollback on Failure
```bash
# Automatic rollback (if readiness probes fail)
# Kubernetes will pause rollout automatically

# Manual rollback to previous version
kubectl rollout undo deployment/backend

# Rollback to specific revision
kubectl rollout undo deployment/backend --to-revision=2

# Check revision history
kubectl rollout history deployment/backend --revision=3
```

#### Canary Deployment
```bash
# Deploy canary version (10% traffic)
kubectl apply -f kubernetes/backend/backend-canary.yaml
kubectl scale deployment/backend-canary --replicas=1

# Monitor metrics
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Query: rate(backend_requests_total[5m])

# If successful, scale main deployment
kubectl set image deployment/backend backend=backend:v2.0
kubectl scale deployment/backend --replicas=3

# Delete canary
kubectl delete deployment/backend-canary
```

### Manual Deployment

```bash
# Deploy manually to VMs
./scripts/deploy_all.sh

# Deploy to Kubernetes
kubectl apply -f kubernetes/

# Check deployment
curl http://192.168.56.11:5000/version
kubectl get pods -l app=backend
```

### Rollback Scripts

```bash
# Rollback VMs to previous version
./scripts/rollback.sh

# Rollback to specific build
./scripts/rollback.sh <build-number>

# Rollback Kubernetes deployment
kubectl rollout undo deployment/backend
kubectl rollout undo deployment/frontend
```

---
<a id="security-rbac"></a>
## 🔐 Security & RBAC

### Role-Based Access Control (Kubernetes)

#### Example 1: Developer Role (Read-Only)

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: default
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log"]
  verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: read-pods
  namespace: default
subjects:
- kind: User
  name: developer
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

#### Example 2: CI/CD ServiceAccount

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: jenkins
  namespace: cicd
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: jenkins-deploy
rules:
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "create", "update", "patch"]
- apiGroups: [""]
  resources: ["pods", "services"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: jenkins-deploy-binding
subjects:
- kind: ServiceAccount
  name: jenkins
  namespace: cicd
roleRef:
  kind: ClusterRole
  name: jenkins-deploy
  apiGroup: rbac.authorization.k8s.io
```

### Network Policies

#### Restrict Backend Access

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 5000
```

### Secrets Management

```bash
# Create secret for database credentials
kubectl create secret generic db-credentials \
  --from-literal=username=admin \
  --from-literal=password=secure-password

# Create secret from file
kubectl create secret generic tls-certs \
  --from-file=tls.crt=path/to/tls.crt \
  --from-file=tls.key=path/to/tls.key

# Use secret in pod
spec:
  containers:
  - name: backend
    env:
    - name: DB_USER
      valueFrom:
        secretKeyRef:
          name: db-credentials
          key: username
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: db-credentials
          key: password
```

### Security Features

- ✅ No sensitive data in plain text
- ✅ SSH key-only authentication
- ✅ UFW firewall with strict rules
- ✅ WireGuard encrypted VPN
- ✅ Fail2Ban intrusion detection
- ✅ Kubernetes RBAC policies
- ✅ Network policies for pod isolation
- ✅ Image vulnerability scanning (Trivy)
- ✅ Resource quotas and limits
- ✅ Secrets stored in Kubernetes Secrets
- ✅ TLS/SSL for external endpoints

---
<a id="backup-restore"></a>
## 💾 Backup & Restore

### VM-Based Backups

#### Automated Backups

```bash
# Backup runs automatically every Sunday at 2:00 AM
# Location: backup server /backup/
# Retention: 4 weeks

# Manual backup
vagrant ssh backup -c "sudo /backup/scripts/backup_full.sh"

# Check backup status
vagrant ssh backup -c "ls -lh /backup/"
```

#### Restore from Backup

```bash
# Restore latest backup
./scripts/restore_from_snapshot.sh

# Restore specific backup
vagrant ssh backup -c "sudo /backup/scripts/restore_full.sh <backup-file>"
```

### Kubernetes Persistent Volume Backups

```bash
# Backup PV data
kubectl get pv
kubectl get pvc

# Export PVC data (example with PostgreSQL)
kubectl exec <postgres-pod> -- pg_dump -U postgres mydb > backup.sql

# Restore PVC data
kubectl exec -i <postgres-pod> -- psql -U postgres mydb < backup.sql
```

### VM Snapshots

```bash
# Take snapshot of all VMs
./scripts/take_snapshot.sh

# List snapshots
vagrant snapshot list

# Restore from snapshot
vagrant snapshot restore <snapshot-name>

# Delete snapshot
vagrant snapshot delete <snapshot-name>
```

---
<a id="horizontal-pod-autoscaling"></a>
## 📈 Horizontal Pod Autoscaling

### HPA Configuration

The frontend deployment includes HPA configured in [`kubernetes/frontend/hpa.yaml`](kubernetes/frontend/hpa.yaml):

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: frontend-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: frontend
  minReplicas: 2             # Always maintain 2 pods minimum
  maxReplicas: 5             # Scale up to 5 pods maximum
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70    # Scale when CPU > 70%
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80    # Scale when Memory > 80%
  behavior:
    scaleUp:
      stabilizationWindowSeconds: 0
      policies:
      - type: Percent
        value: 100
        periodSeconds: 15
      - type: Pods
        value: 2
        periodSeconds: 15
      selectPolicy: Max
    scaleDown:
      stabilizationWindowSeconds: 300    # Wait 5 min before scale down
      policies:
      - type: Percent
        value: 50
        periodSeconds: 15
```

### How HPA Works

1. **Metrics Collection**: Metrics Server collects CPU/Memory from pods
2. **Evaluation**: HPA checks if average exceeds target (70% CPU or 80% Memory)
3. **Scale-Up**: Immediate response, adds up to 100% more pods (max 2 at a time)
4. **Scale-Down**: Conservative, waits 5 minutes, removes max 50% of pods
5. **Limits**: Respects minReplicas (2) and maxReplicas (5)

### Testing HPA

#### Deploy Metrics Server (if not already deployed)

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Verify Metrics Server
kubectl top nodes
kubectl top pods
```

#### Generate Load

```bash
# Install load generator
kubectl run -it --rm load-generator --image=busybox --restart=Never -- /bin/sh

# Inside the pod, generate requests
while true; do wget -q -O- http://frontend:8080; done
```

#### Alternative: Use Apache Bench

```bash
# Install Apache Bench on host
sudo apt install apache-bench

# Port-forward frontend service
kubectl port-forward service/frontend 8080:8080

# Generate load (1000 requests, 10 concurrent)
ab -n 1000 -c 10 http://localhost:8080/
```

#### Monitor HPA Behavior

```bash
# Watch HPA status
kubectl get hpa frontend-hpa --watch

# View HPA details
kubectl describe hpa frontend-hpa

# Check pod count
kubectl get pods -l app=frontend -w

# View resource usage
kubectl top pods -l app=frontend
```

#### Expected Behavior

```bash
# Initial state (2 replicas)
NAME           REFERENCE             TARGETS         MINPODS   MAXPODS   REPLICAS
frontend-hpa   Deployment/frontend   15%/70%, 20%/80%   2         5         2

# Under load (scaling up)
NAME           REFERENCE             TARGETS         MINPODS   MAXPODS   REPLICAS
frontend-hpa   Deployment/frontend   85%/70%, 75%/80%   2         5         4

# Load decreased (scaling down after 5 min)
NAME           REFERENCE             TARGETS         MINPODS   MAXPODS   REPLICAS
frontend-hpa   Deployment/frontend   25%/70%, 30%/80%   2         5         2
```

### HPA Events

```bash
# View HPA scaling events
kubectl get events --field-selector involvedObject.name=frontend-hpa --sort-by='.lastTimestamp'

# Example events:
# Normal  SuccessfulRescale  HPA  New size: 4; reason: cpu resource utilization above target
# Normal  SuccessfulRescale  HPA  New size: 2; reason: All metrics below target
```

---
<a id="troubleshooting"></a>
## 🔍 Troubleshooting

### Common Issues

#### VMs Won't Start

```bash
# Check libvirt status
sudo systemctl status libvirtd

# Restart libvirt
sudo systemctl restart libvirtd

# Destroy and recreate
vagrant destroy -f
vagrant up
```

#### Minikube Issues

```bash
# Delete and recreate cluster
minikube delete
minikube start --cpus=4 --memory=8192 --disk-size=40g

# Check Minikube status
minikube status

# View Minikube logs
minikube logs

# SSH into Minikube
minikube ssh
```

#### Application Not Responding

```bash
# Check container status (VMs)
vagrant ssh app -c "docker ps"

# View logs (VMs)
vagrant ssh app -c "docker logs backend-api"
vagrant ssh web1 -c "docker logs frontend-app"

# Check pods (Kubernetes)
kubectl get pods
kubectl describe pod <pod-name>
kubectl logs <pod-name>

# Restart containers/pods
vagrant ssh app -c "docker restart backend-api"
kubectl rollout restart deployment/backend
```

#### Pod Stuck in Pending

```bash
# Check pod events
kubectl describe pod <pod-name>

# Check node resources
kubectl describe nodes

# Check PVC status
kubectl get pvc

# Common causes:
# - Insufficient CPU/Memory
# - PVC not bound
# - Image pull errors
```

#### Pod in CrashLoopBackOff

```bash
# View pod logs
kubectl logs <pod-name>

# View previous logs (after crash)
kubectl logs <pod-name> --previous

# Check pod events
kubectl describe pod <pod-name>

# Common causes:
# - Application errors
# - Missing dependencies
# - Configuration issues
# - Liveness probe failures
```

#### No Metrics in Grafana

```bash
# Check Prometheus targets (VMs)
curl http://192.168.56.17:9090/api/v1/targets | jq

# Check Prometheus targets (Kubernetes)
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Open: http://localhost:9090/targets

# Verify exporters
curl http://192.168.56.11:9100/metrics
curl http://192.168.56.11:8080/metrics

# Restart Prometheus
vagrant ssh monitoring -c "docker restart prometheus"
kubectl rollout restart -n monitoring deployment/prometheus
```

#### No Logs in Kibana

```bash
# Check Elasticsearch (VMs)
curl http://192.168.56.17:9200/_cluster/health?pretty

# Check Elasticsearch (Kubernetes)
kubectl port-forward -n logging svc/elasticsearch 9200:9200
curl http://localhost:9200/_cluster/health?pretty

# Verify Filebeat/Fluent Bit
vagrant ssh app -c "sudo systemctl status filebeat"
kubectl logs -n logging -l app=fluent-bit

# Check indices
curl http://192.168.56.17:9200/_cat/indices?v
curl http://localhost:9200/_cat/indices?v
```

#### Jenkins Build Fails

```bash
# View Jenkins logs (VMs)
vagrant ssh cicd -c "sudo journalctl -u jenkins -n 100"

# View Jenkins logs (Kubernetes)
kubectl logs -n cicd -l app=jenkins

# Check SSH connectivity
vagrant ssh cicd
ssh devops@192.168.56.11 "docker ps"

# Check Kubernetes connectivity
kubectl get pods -n cicd
kubectl exec -n cicd deployment/jenkins -- kubectl get nodes

# Verify credentials
# Jenkins → Manage Jenkins → Credentials
```

#### HPA Not Scaling

```bash
# Check Metrics Server
kubectl top nodes
kubectl top pods

# If Metrics Server not installed
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml

# Check HPA status
kubectl get hpa
kubectl describe hpa frontend-hpa

# Verify resource requests/limits in deployment
kubectl get deployment frontend -o yaml | grep -A 10 resources
```

### Health Checks

```bash
# Backend health (VMs)
curl http://192.168.56.11:5000/health

# Frontend health (VMs)
curl http://192.168.56.12:8080/health
curl http://192.168.56.13:8080/health

# Backend health (Kubernetes)
kubectl exec <backend-pod> -- curl localhost:5000/health

# Frontend health (Kubernetes)
kubectl exec <frontend-pod> -- curl localhost:8080/health

# Load balancer stats (VMs)
curl http://192.168.56.14/stats

# Ingress status (Kubernetes)
kubectl get ingress
kubectl describe ingress main-ingress

# Prometheus targets (VMs)
curl http://192.168.56.17:9090/api/v1/targets

# Prometheus targets (Kubernetes)
kubectl port-forward -n monitoring svc/prometheus 9090:9090
curl http://localhost:9090/api/v1/targets

# Elasticsearch health (VMs)
curl http://192.168.56.17:9200/_cluster/health?pretty

# Elasticsearch health (Kubernetes)
kubectl port-forward -n logging svc/elasticsearch 9200:9200
curl http://localhost:9200/_cluster/health?pretty
```

### Useful Commands

```bash
# Kubernetes debugging
kubectl get events --sort-by='.lastTimestamp'
kubectl get all --all-namespaces
kubectl describe <resource> <name>
kubectl logs <pod-name> -f
kubectl exec -it <pod-name> -- /bin/sh

# Minikube
minikube dashboard
minikube service list
minikube tunnel
minikube ip

# VM management
vagrant status
vagrant ssh <vm-name>
vagrant reload <vm-name>
vagrant halt
vagrant up

# Docker
docker ps
docker logs <container-name>
docker exec -it <container> /bin/sh
docker stats
```

---
<a id="project-structure"></a>
## 📁 Project Structure

```
sherlock-logs/
├── README.md                   # This file
├── Testing.md                  # Detailed checklist answers
├── MONITORING.md               # Monitoring setup guide
├── KIBANA_DASHBOARDS.md        # Kibana dashboards documentation
├── Vagrantfile                 # VM definitions
├── .env.example                # Environment variables template
├── .env                        # Your config (gitignored)
├── .gitignore                  # Git ignore rules
├── nginx_lb.conf               # Load balancer config
│
├── backend/                    # Backend API
│   ├── app.py                 # Flask application with Prometheus metrics
│   ├── Dockerfile             # Container image
│   ├── requirements.txt       # Python dependencies
│   └── version.txt            # Version tracking
│
├── frontend/                   # Frontend application
│   ├── app.py                 # Flask application
│   ├── index.html             # Web interface
│   ├── styles.css             # Styling
│   ├── Dockerfile             # Container image
│   ├── requirements.txt       # Python dependencies
│   └── version.txt            # Version tracking
│
├── monitoring/                 # Monitoring stack
│   ├── docker-compose.yml     # All monitoring services
│   ├── prometheus/
│   │   ├── prometheus.yml     # Scrape configuration
│   │   └── alerts/            # Alert rules
│   │       ├── infrastructure.yml
│   │       ├── containers.yml
│   │       └── backup.yml
│   ├── alertmanager/
│   │   ├── alertmanager.yml.example  # Template
│   │   └── alertmanager.yml   # Generated config (gitignored)
│   └── grafana/
│       ├── provisioning/      # Auto-provisioning
│       └── dashboards/        # Dashboard JSONs
│
├── logging/                    # Logging stack
│   ├── logstash/
│   │   ├── pipeline/
│   │   │   └── logstash.conf  # Log parsing rules
│   │   └── config/
│   │       └── logstash.yml
│   └── filebeat/
│       └── filebeat.yml       # Log forwarding config
│
├── kubernetes/                 # Kubernetes manifests
│   ├── backend/               # Backend deployment
│   │   ├── deployment.yaml    # Backend pod specs
│   │   └── service.yaml       # ClusterIP service
│   ├── frontend/              # Frontend deployment
│   │   ├── deployment.yaml    # Frontend pod specs
│   │   ├── service.yaml       # ClusterIP service
│   │   └── hpa.yaml           # Horizontal Pod Autoscaler
│   ├── ingress/               # Ingress controller
│   │   └── ingress.yaml       # External access rules
│   ├── storage/               # Persistent volumes
│   │   ├── persistent-volumes.yaml
│   │   └── persistent-volume-claims.yaml
│   ├── monitoring/            # Monitoring in K8s
│   │   ├── namespace.yaml
│   │   ├── prometheus.yaml
│   │   ├── grafana.yaml
│   │   ├── alertmanager.yaml
│   │   └── alerts/
│   │       ├── README.md      # Alert setup guide
│   │       ├── infrastructure.yaml
│   │       ├── pods.yaml
│   │       └── cluster.yaml
│   ├── logging/               # Logging in K8s
│   │   ├── namespace.yaml
│   │   ├── elasticsearch.yaml
│   │   ├── fluent-bit-rbac.yaml
│   │   ├── fluent-bit-configmap.yaml
│   │   ├── fluent-bit-daemonset.yaml
│   │   ├── kibana.yaml
│   │   ├── kibana-dashboards-configmap.yaml
│   │   └── kibana-dashboard-import-job.yaml
│   └── cicd/                  # CI/CD in K8s
│       ├── namespace.yaml
│       ├── jenkins.yaml
│       ├── jenkins-rbac.yaml
│       └── Dockerfile         # Jenkins with kubectl
│
├── scripts/                    # Automation scripts
│   ├── deploy_everything.sh   # One-click deployment
│   ├── deploy_all.sh          # Deploy app components
│   ├── deploy_backend.sh      # Deploy backend
│   ├── deploy_frontend.sh     # Deploy frontend
│   ├── deploy_backup.sh       # Configure backups
│   ├── deploy_cicd.sh         # Setup CI/CD
│   ├── deploy_monitoring.sh   # Deploy monitoring
│   ├── deploy_logging.sh      # Deploy logging
│   ├── deploy_exporters.sh    # Install exporters
│   ├── setup_kubernetes.sh    # Deploy to K8s
│   ├── configure_alertmanager_credentials.sh  # K8s alert config
│   ├── generate_wireguard.sh  # VPN configuration
│   ├── generate_alertmanager_config.sh  # Alert config (VMs)
│   ├── rollback.sh            # Rollback deployment
│   ├── take_snapshot.sh       # VM snapshots
│   └── restore_from_snapshot.sh  # Restore snapshots
│
├── backup/scripts/             # Backup system
│   ├── backup_full.sh         # Full backup
│   ├── restore_full.sh        # Full restore
│   └── setup_cron.sh          # Schedule backups
│
├── cicd/                       # CI/CD pipeline
│   └── Jenkinsfile            # Pipeline definition
│
├── enhanced-loadbalancer/      # Adaptive load balancer
│   └── adaptive-lb-controller/
│       ├── adaptive_lb.py     # Weight adjustment logic
│       ├── Dockerfile
│       └── requirements.txt
│
└── wireguard/                  # VPN configs (generated)
    ├── app.conf
    ├── web1.conf
    ├── web2.conf
    ├── lb.conf
    ├── backup.conf
    ├── cicd.conf
    └── monitoring.conf
```

---
<a id="cleanup"></a>
## 🧹 Cleanup

### Stop VMs

```bash
# Stop all VMs
vagrant halt

# Stop specific VM
vagrant halt app

# Stop Minikube
minikube stop
```

### Destroy Everything

```bash
# Remove all VMs and configs
vagrant destroy -f

# Delete Minikube cluster
minikube delete

# Clean up generated files
rm -rf .vagrant/ wireguard/

# Keep monitoring config if regenerating
# rm monitoring/alertmanager/alertmanager.yml
```

### Start Fresh

```bash
# Complete cleanup and redeploy
vagrant destroy -f
minikube delete
rm -rf .vagrant/ wireguard/
./scripts/deploy_everything.sh
./scripts/setup_kubernetes.sh
```

---
<a id="support"></a>
## 🤝 Support

### Getting Help

1. Check [Troubleshooting](#troubleshooting) section
2. Review logs for specific errors
3. Verify all prerequisites are installed
4. Ensure `.env` is configured correctly
5. Check VM/cluster resources (RAM, disk space, CPU)


## 📚 Additional Resources

### Documentation
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Kibana User Guide](https://www.elastic.co/guide/en/kibana/current/index.html)
- [Jenkins Pipeline Documentation](https://www.jenkins.io/doc/book/pipeline/)

### Project-Specific Docs
- [MONITORING.md](MONITORING.md) - Comprehensive monitoring setup guide
- [KIBANA_DASHBOARDS.md](KIBANA_DASHBOARDS.md) - Kibana dashboard documentation
- [kubernetes/monitoring/alerts/README.md](kubernetes/monitoring/alerts/README.md) - Alert configuration guide

---
<a id="author"></a>
## 👨‍💻 Author

Orvet Priimägi


