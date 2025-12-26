# Sherlock Logs 🕵️

**Complete automated DevOps infrastructure with monitoring, logging, alerting, and CI/CD**

A production-ready distributed web application infrastructure featuring 7 VMs, containerized applications, comprehensive observability, and automated deployment pipelines.

---

## 📋 Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Features](#features)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Manual Deployment](#manual-deployment)
- [Access Points](#access-points)
- [Monitoring & Alerting](#monitoring--alerting)
- [CI/CD Pipeline](#cicd-pipeline)
- [Backup & Restore](#backup--restore)
- [Troubleshooting](#troubleshooting)
- [Project Structure](#project-structure)

---

## 🎯 Overview

This project implements a complete DevOps infrastructure that demonstrates:

- **Infrastructure as Code**: Vagrant + libvirt
- **Containerization**: Docker with multi-container applications
- **Monitoring**: Prometheus + Grafana + Node Exporter
- **Logging**: ELK Stack (Elasticsearch, Logstash, Kibana) + Filebeat
- **Alerting**: Alertmanager with email notifications
- **Load Balancing**: Nginx with adaptive weight distribution
- **Security**: WireGuard VPN mesh, UFW firewall, Fail2Ban
- **CI/CD**: Jenkins with pipeline-as-code
- **Backup**: Automated weekly backups with restore capability
- **Orchestration**: Kubernetes (Minikube) deployment option

---

## 🏗️ Architecture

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

## ✨ Features

### Infrastructure
- ✅ 7 VMs with automated provisioning
- ✅ WireGuard VPN mesh network (10.0.0.0/24)
- ✅ UFW firewall with default-deny policy
- ✅ Fail2Ban intrusion prevention
- ✅ SSH key-only authentication

### Application
- ✅ Python Flask backend API with metrics
- ✅ Frontend web application
- ✅ Docker containerization
- ✅ Nginx load balancer with health checks
- ✅ Adaptive weight distribution

### Monitoring & Observability
- ✅ Prometheus metrics collection
- ✅ Grafana dashboards (VM, Container, Application)
- ✅ Node Exporter system metrics
- ✅ cAdvisor container metrics
- ✅ ELK Stack centralized logging
- ✅ Filebeat log forwarding
- ✅ Alertmanager email notifications

### CI/CD
- ✅ Jenkins pipeline automation
- ✅ Automated testing and security scans
- ✅ Docker image building
- ✅ Multi-server deployment
- ✅ Automatic rollback on failure

### Backup & Recovery
- ✅ Weekly automated backups
- ✅ 4-week retention policy
- ✅ Full system restore capability
- ✅ VM snapshot support

---

## 📦 Prerequisites

### Required Software

| Software | Version | Purpose |
|----------|---------|---------|
| Vagrant | 2.3+ | VM orchestration |
| libvirt | Latest | Virtualization provider |
| KVM/QEMU | Latest | Hypervisor |
| WireGuard | Latest | VPN mesh network |
| kubectl | Latest | Kubernetes management |

### System Requirements

- **OS**: Linux (tested on Ubuntu 24.04)
- **RAM**: 16GB minimum (monitoring VM requires 4GB)
- **Disk**: 80GB free space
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

# Generate SSH key (if needed)
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

---

## 🚀 Quick Start

### Step 1: Clone Repository

```bash
git clone https://gitea.kood.tech/orvetpriimagi/sherlock-logs
cd sherlock-logs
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
DISCORD_WEBHOOK_URL="https://discord.com/api/webhooks/123456789/ABCDEF..." #Discord webhook url
```

**Gmail App Password**: [Generate here](https://support.google.com/accounts/answer/185833)

### Step 3: Generate Alertmanager Config

```bash
./scripts/generate_alertmanager_config.sh
```

### Step 4: Deploy Everything

```bash
./scripts/deploy_everything.sh
```

**What This Does:**
1. Generates WireGuard VPN configurations
2. Creates and provisions 7 VMs
3. Deploys backend and frontend applications
4. Configures backup system
5. Sets up Jenkins CI/CD
6. Runs health checks on all services

**Duration**: 
- First run: 60-90 minutes (downloads images)
- Subsequent runs: 20-30 minutes (cached images)

### Step 5: Deploy Monitoring & Logging

The monitoring and logging stack must be deployed separately:

```bash
# Deploy Prometheus + Grafana + Alertmanager
./scripts/deploy_monitoring.sh

# Deploy ELK Stack (Elasticsearch, Logstash, Kibana)
./scripts/deploy_logging.sh

# Install Node Exporter, cAdvisor, and Filebeat on all VMs
./scripts/deploy_exporters.sh
```

**Note**: These scripts require the VMs to be running (from Step 4).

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
# Monitoring stack
./scripts/deploy_monitoring.sh

# Logging stack
./scripts/deploy_logging.sh

# Exporters on all VMs
./scripts/deploy_exporters.sh
```

### 7. Kubernetes

```bash
./scripts/setup_kubernetes.sh
```

---

## 🌐 Access Points

### Application

| Service | URL | Notes |
|---------|-----|-------|
| Load Balancer | http://localhost:8080 | Main application entry |
| Backend API | http://192.168.56.11:5000 | Direct backend access |
| Web Server 1 | http://192.168.56.12:8080 | Direct frontend access |
| Web Server 2 | http://192.168.56.13:8080 | Direct frontend access |

### Monitoring & Logs

| Service | URL | Credentials |
|---------|-----|-------------|
| Grafana | http://192.168.56.17:3000 | admin/admin |
| Prometheus | http://192.168.56.17:9090 | None |
| Alertmanager | http://192.168.56.17:9093 | None |
| Kibana | http://192.168.56.17:5601 | None |
| Elasticsearch | http://192.168.56.17:9200 | None |

### CI/CD

| Service | URL | Setup |
|---------|-----|-------|
| Jenkins | http://localhost:9090 | See [CI/CD Setup](#cicd-pipeline) |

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
```

---

## 📊 Monitoring & Alerting

### Dashboards

Access Grafana at http://192.168.56.17:3000

**Available Dashboards:**
1. **VM Performance**: CPU, memory, disk, network for all VMs
2. **Container Metrics**: Docker resource usage
3. **Load Balancer Stats**: Request distribution and health
4. **Application Performance**: API response times and errors
5. **Backup Status**: Backup health monitoring

### Alerts

Configured alerts (sent via email):

**Infrastructure:**
- CPU > 80% for 5 minutes
- Memory > 90% for 5 minutes
- Disk space < 20%
- VM unreachable

**Containers:**
- Container restarts > 3 in 15 minutes
- Container memory > 80% of limit
- Backend/Frontend down

**Application:**
- High error rate
- Slow response times

**Backup:**
- Backup failure
- Backup disk full

### Testing Alerts

```bash
# Trigger CPU alert
ssh devops@192.168.56.11 "stress-ng --cpu 4 --timeout 360s"

# Trigger memory alert
ssh devops@192.168.56.11 "stress-ng --vm 2 --vm-bytes 90% --timeout 360s"

# View active alerts
curl http://192.168.56.17:9093/api/v2/alerts | jq
```

### Logs

Access Kibana at http://192.168.56.17:5601

**Available Logs:**
- System logs (syslog, auth.log)
- Application logs (backend, frontend)
- Docker container logs
- Nginx access/error logs
- Jenkins build logs

**Search Examples:**
```bash
# Search for errors
message: "error" AND severity: "ERROR"

# Filter by service
container.name: "backend-api"

# Time range
@timestamp: [now-1h TO now]
```

---

## 🔄 CI/CD Pipeline

### Initial Setup

1. **Access Jenkins**
   ```bash
   # Open browser
   http://localhost:9090
   
   # Get initial password
   vagrant ssh cicd -c "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
   ```

2. **Install Plugins**
   - Select "Install suggested plugins"
   - Wait for installation to complete

3. **Create Admin User**
   - Username: admin
   - Password: <your-password>
   - Email: <your-email>

4. **Configure Credentials**
   - Navigate to: Manage Jenkins → Credentials
   - Add SSH key for server access
   - Add Git credentials (if using private repo)

### Create Pipeline Job

1. Click "New Item"
2. Name: `automation-alchemy-pipeline`
3. Type: "Pipeline"
4. Configure:
   - **Build Triggers**: Poll SCM
   - **Schedule**: `H/2 * * * *` (every 2 minutes)
   - **Pipeline Definition**: Pipeline script from SCM
   - **SCM**: Git
   - **Repository URL**: Your Git repository
   - **Script Path**: `cicd/Jenkinsfile`
5. Save

### Pipeline Features

The pipeline automatically:
1. ✅ Checks out code from Git
2. ✅ Runs Pylint and Flake8 linting
3. ✅ Performs security scans (Bandit, Safety)
4. ✅ Builds Docker images
5. ✅ Runs tests
6. ✅ Deploys to all servers
7. ✅ Verifies deployment health
8. ✅ Rolls back on failure

### Manual Deployment

```bash
# Deploy manually
./scripts/deploy_all.sh

# Check deployment
curl http://192.168.56.11:5000/version
curl http://192.168.56.12:8080/health
```

### Rollback

```bash
# Rollback to previous version
./scripts/rollback.sh

# Rollback to specific build
./scripts/rollback.sh <build-number>
```

---

## 💾 Backup & Restore

### Backup Schedule

- **Frequency**: Weekly (Sunday 2:00 AM)
- **Retention**: 4 weeks
- **Location**: `/backup/` on backup server
- **Method**: rsync + tar compression

### Manual Backup

```bash
# Trigger manual backup
vagrant ssh backup -c "sudo /opt/backup-scripts/backup_full.sh"

# Check backup status
vagrant ssh backup -c "ls -lh /backup/"
```

### Restore

```bash
# Full system restore
vagrant ssh backup -c "sudo /opt/backup-scripts/restore_full.sh"

# Restore specific VM
vagrant ssh backup -c "sudo /opt/backup-scripts/restore_vm.sh app"
```

### VM Snapshots

```bash
# Create snapshots of all VMs
./scripts/take_snapshot.sh

# Restore from snapshots
./scripts/restore_from_snapshot.sh
```

---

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

#### Application Not Responding

```bash
# Check container status
vagrant ssh app -c "docker ps"

# View logs
vagrant ssh app -c "docker logs backend-api"
vagrant ssh web1 -c "docker logs frontend-app"

# Restart containers
vagrant ssh app -c "docker restart backend-api"
```

#### No Metrics in Grafana

```bash
# Check Prometheus targets
curl http://192.168.56.17:9090/api/v1/targets | jq

# Verify exporters
curl http://192.168.56.11:9100/metrics
curl http://192.168.56.11:8080/metrics

# Restart Prometheus
vagrant ssh monitoring -c "docker restart prometheus"
```

#### No Logs in Kibana

```bash
# Check Elasticsearch
curl http://192.168.56.17:9200/_cluster/health?pretty

# Verify Filebeat
vagrant ssh app -c "sudo systemctl status filebeat"

# Check indices
curl http://192.168.56.17:9200/_cat/indices?v
```

#### Jenkins Build Fails

```bash
# View Jenkins logs
vagrant ssh cicd -c "sudo journalctl -u jenkins -n 100"

# Check SSH connectivity
vagrant ssh cicd
ssh devops@192.168.56.11 "docker ps"

# Verify credentials
# Jenkins → Manage Jenkins → Credentials
```

### View Logs

```bash
# Backend logs
vagrant ssh app -c "docker logs backend-api --tail 50"

# Frontend logs
vagrant ssh web1 -c "docker logs frontend-app --tail 50"

# Nginx logs
vagrant ssh lb -c "sudo tail -100 /var/log/nginx/error.log"

# Adaptive LB logs
vagrant ssh lb -c "sudo journalctl -u adaptive-lb -f"

# Prometheus logs
vagrant ssh monitoring -c "docker logs prometheus --tail 50"

# Filebeat logs
vagrant ssh app -c "sudo journalctl -u filebeat -n 50"
```

### Health Checks

```bash
# Backend health
curl http://192.168.56.11:5000/health

# Frontend health
curl http://192.168.56.12:8080/health
curl http://192.168.56.13:8080/health

# Load balancer stats
curl http://192.168.56.14/stats

# Prometheus targets
curl http://192.168.56.17:9090/api/v1/targets

# Elasticsearch health
curl http://192.168.56.17:9200/_cluster/health?pretty
```

---

## 📁 Project Structure

```
automation-alchemy/
├── README.md                   # This file
├── answers.md                  # Detailed checklist answers
├── MONITORING.md               # Monitoring setup guide
├── spec.md                     # Project specification
├── sherlock_checklist.md       # Implementation checklist
├── Vagrantfile                 # VM definitions
├── .env.example                # Environment variables template
├── .env                        # Your config (gitignored)
├── nginx_lb.conf               # Load balancer config
│
├── backend/                    # Backend API
│   ├── app.py                 # Flask application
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
│   ├── frontend/              # Frontend deployment
│   ├── ingress/               # Ingress controller
│   ├── monitoring/            # Monitoring in K8s
│   └── storage/               # Persistent volumes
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
│   ├── generate_wireguard.sh  # VPN configuration
│   ├── generate_alertmanager_config.sh  # Alert config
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

## 🧹 Cleanup

### Stop VMs

```bash
# Stop all VMs
vagrant halt

# Stop specific VM
vagrant halt app
```

### Destroy Everything

```bash
# Remove all VMs and configs
vagrant destroy -f

# Clean up generated files
rm -rf .vagrant/ wireguard/

# Keep monitoring config if regenerating
# rm monitoring/alertmanager/alertmanager.yml
```

### Start Fresh

```bash
# Complete cleanup and redeploy
vagrant destroy -f
rm -rf .vagrant/ wireguard/
./scripts/deploy_everything.sh
```

---


## 🤝 Support

### Getting Help

1. Check [Troubleshooting](#troubleshooting) section
2. Review logs for specific errors
3. Verify all prerequisites are installed
4. Ensure `.env` is configured correctly
5. Check VM resources (RAM, disk space)

### Common Questions

**Q: Why is deployment so slow?**
A: First run downloads base images (~5GB). Subsequent runs are faster.

**Q: Why do I need 16GB RAM?**
A: Monitoring VM (Prometheus, Grafana, ELK) requires 4GB alone.

**Q: Can I reduce VM count?**
A: Yes, but you'll lose high availability and monitoring capabilities.

**Q: How do I update the application?**
A: Push to Git (if Jenkins is configured) or run `./scripts/deploy_all.sh`

**Q: Are passwords secure?**
A: Yes. `.env` is gitignored, SSH uses keys only, VPN encrypts traffic.

---


## 👨‍💻 Author

Orvet Priimägi

---
