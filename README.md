# Automation Alchemy 🔮

Complete automated infrastructure deployment with comprehensive monitoring, logging, alerting, and CI/CD pipeline for a distributed web application.

## Overview

This project implements a fully automated DevOps infrastructure featuring:

- **7 Virtual Machines**: App server, 2 web servers, load balancer, backup server, CI/CD server, monitoring/logging server
- **Containerization**: Docker containers for backend, frontend, and services
- **Load Balancing**: Adaptive weighted load balancer with Nginx
- **Monitoring Stack**: Prometheus + Grafana for metrics visualization
- **Logging Stack**: ELK (Elasticsearch, Logstash, Kibana) for centralized logging
- **Alerting**: Alertmanager with email notifications
- **VPN**: WireGuard mesh network for secure inter-VM communication
- **Backup System**: Automated weekly backups with restore capability
- **CI/CD Pipeline**: Jenkins-based continuous integration and deployment
- **Kubernetes**: Minikube deployment with Ingress
- **Security**: SSH key authentication, UFW firewall, Fail2Ban IPS

## Architecture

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

## Prerequisites

- **Linux host machine** (tested on Ubuntu 24.04)
- **Vagrant 2.3+** with libvirt provider
- **KVM/QEMU** virtualization
- **WireGuard** tools installed
- **Minimum Resources**: 16GB RAM, 80GB disk space (due to monitoring/logging VM)
- **SSH key pair**: `~/.ssh/id_ed25519` (will be used for authentication)
- **kubectl** (for Kubernetes management)

### Install Prerequisites

```bash
# Install Vagrant and libvirt
sudo apt update
sudo apt install vagrant vagrant-libvirt qemu-kvm libvirt-daemon-system

# Install WireGuard
sudo apt install wireguard wireguard-tools

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Generate SSH key if you don't have one
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

## Quick Start (One-Click Deployment)

### 1. Set Up Environment Variables

Create a `.env` file from the example:

```bash
cp .env.example .env
```

Edit `.env` and configure:

```bash
DEVOPS_SUDO_PASS='your-password'
ALERT_EMAIL='your-email@gmail.com'
ALERT_SMTP_PASSWORD='your-gmail-app-password'
```

**Note**: For Gmail, use an [App Password](https://support.google.com/accounts/answer/185833).

### 2. Generate Alertmanager Configuration

```bash
./scripts/generate_alertmanager_config.sh
```

This creates `monitoring/alertmanager/alertmanager.yml` with your email settings.

### 3. Deploy Everything

Deploy everything from scratch with a single command:

```bash
./scripts/deploy_everything.sh
```

Or with inline password (not recommended for production):

```bash
DEVOPS_SUDO_PASS='your-password' ./scripts/deploy_everything.sh
```

This will:
1. ✅ Generate WireGuard VPN configurations
2. ✅ Create and provision 7 VMs (including monitoring/logging)
3. ✅ Deploy backend and frontend applications
4. ✅ Configure backup system
5. ✅ Set up Jenkins CI/CD pipeline
6. ✅ Deploy monitoring stack (Prometheus, Grafana, Node Exporter)
7. ✅ Deploy logging stack (ELK: Elasticsearch, Logstash, Kibana)
8. ✅ Configure Alertmanager with email notifications
9. ✅ Set up Filebeat on all VMs for log forwarding

**Estimated Time**: 
- First run (downloading base images): 45-120 minutes depending on internet speed and RAM
- Subsequent runs (images cached): 20-40 minutes
- With 16GB RAM: 90-120 minutes (monitoring VM is resource-intensive)

**Note**: The monitoring/logging VM requires significant resources (4GB RAM, 2 vCPUs).

## Manual Deployment

### Step 1: Generate VPN Configuration

```bash
./scripts/generate_wireguard.sh
```

This creates a WireGuard mesh network configuration for all VMs.

### Step 2: Start VMs

```bash
# Start all VMs
vagrant up

# Or start individual VMs
vagrant up app
vagrant up web1 web2
vagrant up lb
vagrant up backup
vagrant up cicd
vagrant up monitoring
```

### Step 3: Deploy Application

```bash
# Deploy backend API
./scripts/deploy_backend.sh

# Deploy frontend to web servers
./scripts/deploy_frontend.sh 192.168.56.12
./scripts/deploy_frontend.sh 192.168.56.13

# Or deploy everything at once
./scripts/deploy_all.sh
```

### Step 4: Configure Backup System

```bash
./scripts/deploy_backup.sh
```

This sets up automated weekly backups with 4-week retention.

### Step 5: Set Up CI/CD

```bash
./scripts/deploy_cicd.sh
```

This installs and configures Jenkins on the CI/CD server.

### Step 6: Set Up Kubernetes (Optional)

```bash
./scripts/setup_kubernetes.sh
```

This deploys the application to Minikube with Ingress.

## Access Points

### Web Application
- **Load Balancer**: http://localhost:8080 or http://192.168.56.14
- **Backend API**: http://192.168.56.11:5000/metrics
- **Web Server 1**: http://192.168.56.12:8080
- **Web Server 2**: http://192.168.56.13:8080

### Monitoring & Observability
- **Grafana**: http://192.168.56.17:3000 (admin/admin)
- **Prometheus**: http://192.168.56.17:9090
- **Alertmanager**: http://192.168.56.17:9093
- **Kibana**: http://192.168.56.17:5601
- **Elasticsearch**: http://192.168.56.17:9200

### CI/CD Pipeline
- **Jenkins**: http://localhost:9090 or http://192.168.56.16:8080
- **Initial Password**: 
  ```bash
  vagrant ssh cicd -c "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
  ```

### Kubernetes (if deployed)
- **Minikube Dashboard**: 
  ```bash
  minikube dashboard
  ```
- **Backend**: http://192.168.56.11:30080
- **Frontend**: http://192.168.56.11:30081

## SSH Access

All VMs use the `devops` user with SSH key authentication:

```bash
ssh devops@192.168.56.11  # App server
ssh devops@192.168.56.12  # Web server 1
ssh devops@192.168.56.13  # Web server 2
ssh devops@192.168.56.14  # Load balancer
ssh devops@192.168.56.15  # Backup server
ssh devops@192.168.56.16  # CI/CD server
ssh devops@192.168.56.17  # Monitoring/Logging server
```

Or use Vagrant:

```bash
vagrant ssh app
vagrant ssh web1
vagrant ssh web2
vagrant ssh lb
vagrant ssh backup
vagrant ssh cicd
vagrant ssh monitoring
```

## Monitoring & Alerting

### Available Metrics

The system collects and visualizes:

- **VM Metrics**: CPU, memory, disk usage, network I/O
- **Container Metrics**: Docker container resources
- **Application Metrics**: API response times, error rates, request counts
- **Load Balancer**: Request distribution, upstream health
- **Backup Status**: Backup success/failure, disk usage

### Grafana Dashboards

Pre-configured dashboards available at http://192.168.56.17:3000:

1. **VM Performance**: All server metrics
2. **Container Metrics**: Docker resource usage
3. **Load Balancer Stats**: Traffic distribution
4. **Application Performance**: API metrics
5. **Backup Status**: Backup health monitoring

### Alert Rules

Alerts are configured for:

**Infrastructure:**
- CPU > 80% for 5 minutes
- Memory > 90% for 5 minutes
- Disk free < 20%
- VM unreachable

**Containers:**
- Container restarts > 3 in 15 minutes
- Container memory > 80% of limit
- Backend/Frontend container down

**Application:**
- API error rate spike
- High response latency

**Backup:**
- Backup failure
- Backup disk > 80%

**Jenkins:**
- Build failure
- Agent disconnected

Alerts are sent via email (configured in `.env`).

### Testing Alerts

```bash
# CPU alert
ssh devops@192.168.56.11 "stress-ng --cpu 4 --timeout 360s"

# Memory alert
ssh devops@192.168.56.11 "stress-ng --vm 2 --vm-bytes 90% --timeout 360s"

# Disk alert
ssh devops@192.168.56.11 "fallocate -l 10G /tmp/large_file.img"

# View alerts
curl http://192.168.56.17:9093/api/v2/alerts | jq
```

## Centralized Logging

### Log Collection

**Filebeat** is deployed on all VMs and forwards logs to Logstash:
- System logs (/var/log/syslog, /var/log/auth.log)
- Docker container logs
- Application logs

**Logstash** parses and enriches logs, then stores in Elasticsearch.

**Kibana** provides search and visualization at http://192.168.56.17:5601.

### Viewing Logs

```bash
# Query logs via Elasticsearch
curl 'http://192.168.56.17:9200/_search?q=message:error&pretty'

# Access Kibana for visual analysis
open http://192.168.56.17:5601
```

### Pre-configured Kibana Dashboards

1. **System Overview**: Log volume, top processes
2. **Security Events**: Authentication attempts, firewall blocks
3. **Docker Logs**: Container events and errors
4. **Application Logs**: API requests and errors

## CI/CD Pipeline

### Jenkins Setup

1. **Access Jenkins** at http://localhost:9090
2. **Get initial password**:
   ```bash
   vagrant ssh cicd -c "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
   ```
3. **Install suggested plugins**
4. **Create admin user**
5. **Configure credentials** for Git and server access

### Pipeline Features

- ✅ **Code Quality**: Pylint, Flake8 linting
- ✅ **Security Scanning**: Bandit, Safety vulnerability checks
- ✅ **Docker Build**: Build backend and frontend images
- ✅ **Deployment**: Automated deployment to all servers
- ✅ **Health Checks**: Verify deployment success
- ✅ **Rollback**: Automatic rollback on failure
- ✅ **Notifications**: Build status logging

### Create Jenkins Pipeline Job

1. Access Jenkins web interface
2. Click **"New Item"**
3. Enter name: **"automation-alchemy-pipeline"**
4. Select **"Pipeline"**
5. Under **Pipeline** section:
   - Triggers: Poll SCM
    - Schedule: H/2 * * * *  
   - Definition: **Pipeline script from SCM**
   - SCM: **Git**
   - Repository URL: Your Git repository
   - Script Path: **cicd/Jenkinsfile**
6. Click **Save**

### Trigger Deployment

Once configured, any Git push will automatically:
1. Checkout code
2. Run linting and security scans
3. Build Docker images
4. Run tests
5. Deploy to all servers
6. Verify deployment health
7. Rollback on failure

## Backup and Restore

### Automatic Backups

Backups run weekly on Sundays at 2 AM:
- Full system backup (code, Docker images, configurations)
- 4-week retention policy
- Stored on backup server (192.168.56.15)

### Manual Backup

```bash
vagrant ssh backup -c "sudo /opt/backup-scripts/backup_full.sh"
```

### Restore from Backup

```bash
# List available backups
vagrant ssh backup -c "ls -lh /backup/full/"

# Restore specific backup
vagrant ssh backup -c "sudo /opt/backup-scripts/restore_full.sh /backup/full/backup-YYYYMMDD-HHMMSS.tar.gz"
```

## Testing

### Load Balancer Distribution

```bash
# Send 100 requests
for i in {1..100}; do
  curl -s http://192.168.56.14/ | grep "Served by"
done | sort | uniq -c
```

### API Health Checks

```bash
# Backend health
curl http://192.168.56.11:5000/health

# Frontend health
curl http://192.168.56.12:8080/health
curl http://192.168.56.13:8080/health

# Version check
curl http://192.168.56.11:5000/version
```

### Adaptive Load Balancing

```bash
# Check load balancer stats
curl http://192.168.56.14/stats

# Monitor weight adjustments
ssh devops@192.168.56.14 "sudo journalctl -u adaptive-lb -f"
```

### Performance Testing

```bash
# Install Apache Bench
sudo apt install apache2-utils

# Run load test
ab -n 1000 -c 10 http://192.168.56.14/
```

### Monitoring Tests

```bash
# Check Prometheus targets
curl http://192.168.56.17:9090/api/v1/targets | jq '.data.activeTargets[] | {job: .labels.job, health: .health}'

# Query metrics
curl 'http://192.168.56.17:9090/api/v1/query?query=up' | jq

# Check Elasticsearch health
curl http://192.168.56.17:9200/_cluster/health?pretty
```

## Rollback

If a deployment fails, you can manually rollback:

```bash
# Rollback to previous version
./scripts/rollback.sh

# Rollback to specific version
./scripts/rollback.sh <build-number>
```

The Jenkins pipeline automatically rolls back on deployment failure.

## Troubleshooting

### View Service Logs

```bash
# Backend logs
vagrant ssh app -c "docker logs backend-api"

# Frontend logs
vagrant ssh web1 -c "docker logs frontend-app"

# Nginx logs
vagrant ssh lb -c "sudo tail -f /var/log/nginx/error.log"

# Jenkins logs
vagrant ssh cicd -c "sudo journalctl -u jenkins -f"

# Adaptive load balancer logs
vagrant ssh lb -c "sudo journalctl -u adaptive-lb -f"

# Prometheus logs
vagrant ssh monitoring -c "docker logs prometheus"

# Filebeat logs
vagrant ssh app -c "sudo journalctl -u filebeat -f"
```

### Restart Services

```bash
# Restart backend
vagrant ssh app -c "docker restart backend-api"

# Restart frontend
vagrant ssh web1 -c "docker restart frontend-app"
vagrant ssh web2 -c "docker restart frontend-app"

# Restart load balancer
vagrant ssh lb -c "sudo systemctl restart nginx adaptive-lb"

# Restart Jenkins
vagrant ssh cicd -c "sudo systemctl restart jenkins"

# Restart monitoring stack
vagrant ssh monitoring -c "cd /opt/monitoring && docker-compose restart"
```

### Check Firewall Rules

```bash
vagrant ssh app -c "sudo ufw status verbose"
```

### Rebuild VM

If a VM is corrupted:

```bash
vagrant destroy app
vagrant up app
./scripts/deploy_backend.sh
```

### Monitoring Issues

```bash
# No metrics in Grafana
ssh devops@192.168.56.17
curl http://prometheus:9090/api/v1/targets  # Check Prometheus targets

# No logs in Kibana
curl http://192.168.56.17:9200/_cat/indices?v  # Check Elasticsearch indices
sudo systemctl status filebeat  # Check Filebeat on source VM
```

## Cleanup

### Stop VMs

```bash
vagrant halt
```

### Destroy Everything

```bash
vagrant destroy -f
rm -rf .vagrant/ wireguard/
```

## Security Features

- ✅ **SSH key-only authentication** (passwords disabled)
- ✅ **Root login disabled**
- ✅ **UFW firewall** with default-deny policy
- ✅ **Fail2Ban** intrusion prevention system
- ✅ **WireGuard VPN** encrypted mesh network
- ✅ **Automatic security updates**
- ✅ **Secure file permissions** (umask 027)
- ✅ **Minimal attack surface** (only necessary ports open)
- ✅ **Secrets management** (environment variables, not committed)

## Technologies Used

- **Automation**: Vagrant, Bash scripting
- **Virtualization**: KVM/libvirt
- **Containerization**: Docker, Docker Compose
- **Orchestration**: Kubernetes (Minikube)
- **Web Servers**: Nginx (load balancer), Flask (application)
- **Monitoring**: Prometheus, Grafana, Node Exporter
- **Logging**: ELK Stack (Elasticsearch, Logstash, Kibana), Filebeat
- **Alerting**: Alertmanager
- **CI/CD**: Jenkins with pipeline-as-code
- **VPN**: WireGuard
- **Security**: UFW, Fail2Ban, SSH hardening
- **Backup**: rsync, tar, cron

## Project Structure

```
automation-alchemy/
├── Vagrantfile                 # VM definitions and provisioning
├── README.md                   # This file
├── .env.example                # Environment variables template
├── .gitignore                  # Git ignore rules
├── nginx_lb.conf               # Nginx load balancer configuration
├── answers.md                  # Detailed answers to all checklist items
├── MONITORING.md               # Monitoring setup documentation
├── spec.md                     # Project specification
├── sherlock_checklist.md       # Implementation checklist
├── backend/                    # Backend API application
│   ├── Dockerfile
│   ├── app.py
│   ├── version.txt
│   └── requirements.txt
├── frontend/                   # Frontend web application
│   ├── Dockerfile
│   ├── app.py
│   ├── index.html
│   ├── styles.css
│   ├── version.txt
│   └── requirements.txt
├── monitoring/                 # Monitoring stack configuration
│   ├── docker-compose.yml
│   ├── prometheus/
│   │   ├── prometheus.yml
│   │   └── alerts/
│   ├── alertmanager/
│   │   ├── alertmanager.yml.example
│   │   └── alertmanager.yml  (generated, not in git)
│   └── grafana/
│       ├── provisioning/
│       └── dashboards/
├── logging/                    # Logging stack configuration
│   ├── logstash/
│   │   ├── pipeline/
│   │   └── config/
│   └── filebeat/
│       └── filebeat.yml
├── kubernetes/                 # Kubernetes manifests
│   ├── backend/
│   ├── frontend/
│   ├── ingress/
│   └── ...
├── scripts/                    # Deployment and automation scripts
│   ├── deploy_everything.sh    # One-click full deployment
│   ├── deploy_all.sh           # Deploy all application components
│   ├── deploy_backend.sh       # Deploy backend API
│   ├── deploy_frontend.sh      # Deploy frontend application
│   ├── deploy_backup.sh        # Configure backup system
│   ├── deploy_cicd.sh          # Set up CI/CD server
│   ├── setup_kubernetes.sh     # Deploy to Kubernetes
│   ├── generate_wireguard.sh   # Generate VPN configurations
│   ├── generate_alertmanager_config.sh  # Generate alertmanager config
│   ├── rollback.sh             # Rollback to previous version
│   ├── take_snapshot.sh        # Take VM snapshots
│   └── restore_from_snapshot.sh # Restore from snapshots
├── backup/scripts/             # Backup system scripts
│   ├── backup_full.sh          # Full system backup
│   ├── restore_full.sh         # Full system restore
│   └── setup_cron.sh           # Configure backup schedule
├── cicd/                       # CI/CD pipeline configuration
│   └── Jenkinsfile             # Jenkins pipeline definition
└── enhanced-loadbalancer/      # Adaptive load balancer
    └── adaptive-lb-controller/
        ├── adaptive_lb.py
        ├── Dockerfile
        └── requirements.txt
```

## Performance Metrics

- **Startup Time**: ~60-120 minutes (first run with downloads)
- **Deployment Time**: ~2-3 minutes (application updates)
- **Total VM Resources**: 16GB RAM, 8 vCPUs
- **Monitoring VM**: 4GB RAM, 2 vCPUs
- **Backup Time**: ~5 minutes (full system)
- **Restore Time**: ~10 minutes (full system)
- **Average Response Time**: <100ms
- **Metrics Retention**: 15 days (Prometheus)
- **Logs Retention**: 30 days (Elasticsearch)

## Monitoring & Observability

The infrastructure provides comprehensive observability:

### Metrics (Prometheus/Grafana)
- CPU usage, frequency, and load
- Memory usage (total, used, available)
- Disk I/O and usage
- Network throughput
- Docker container stats
- Application-specific metrics
- System uptime and load

### Logs (ELK Stack)
- System logs (syslog, auth.log)
- Application logs
- Docker container logs
- Nginx access and error logs
- Jenkins build logs
- Centralized search and analysis

### Alerts
- Real-time notifications via email
- Threshold-based alerts
- Trend-based alerts
- Alert grouping and deduplication
- Configurable alert routes

## High Availability Features

- **Load Balancing**: Distributes traffic across 2 web servers
- **Adaptive Weighting**: Automatically adjusts based on server load
- **Health Checks**: Monitors server health and removes unhealthy nodes
- **Auto-restart**: Docker containers restart on failure
- **Backup & Restore**: Weekly automated backups with quick restore
- **Rollback**: Quick rollback to previous working version
- **Monitoring**: 24/7 metrics collection and alerting
- **Centralized Logging**: All logs in one place for troubleshooting

## Quick Reference Card

### Essential Commands

```bash
# Start everything
./scripts/deploy_everything.sh

# Stop all VMs
vagrant halt

# Restart a VM
vagrant reload app

# Check VM status
vagrant status

# Deploy application
./scripts/deploy_all.sh

# Manual backup
vagrant ssh backup -c "sudo /opt/backup-scripts/backup_full.sh"

# View logs
vagrant ssh app -c "docker logs backend-api"

# Rollback
./scripts/rollback.sh

# Destroy everything
vagrant destroy -f
```

### Port Reference

| Service | VM | Port | Access |
|---------|-----|------|--------|
| Load Balancer | lb | 80 | http://localhost:8080 |
| Backend API | app | 5000 | http://192.168.56.11:5000 |
| Frontend | web1 | 8080 | http://192.168.56.12:8080 |
| Frontend | web2 | 8080 | http://192.168.56.13:8080 |
| Jenkins | cicd | 8080 | http://localhost:9090 |
| Grafana | monitoring | 3000 | http://192.168.56.17:3000 |
| Prometheus | monitoring | 9090 | http://192.168.56.17:9090 |
| Alertmanager | monitoring | 9093 | http://192.168.56.17:9093 |
| Kibana | monitoring | 5601 | http://192.168.56.17:5601 |
| Elasticsearch | monitoring | 9200 | http://192.168.56.17:9200 |
| SSH | all | 22 | ssh devops@192.168.56.X |
| WireGuard | all | 51820 | VPN mesh network |

### Key File Locations

| Component | Path |
|-----------|------|
| Backend App | [`backend/app.py`](backend/app.py) |
| Frontend App | [`frontend/app.py`](frontend/app.py) |
| Prometheus Config | [`monitoring/prometheus/prometheus.yml`](monitoring/prometheus/prometheus.yml) |
| Alert Rules | [`monitoring/prometheus/alerts/`](monitoring/prometheus/alerts/) |
| Grafana Dashboards | [`monitoring/grafana/dashboards/`](monitoring/grafana/dashboards/) |
| Logstash Config | [`logging/logstash/pipeline/logstash.conf`](logging/logstash/pipeline/logstash.conf) |
| Filebeat Config | [`logging/filebeat/filebeat.yml`](logging/filebeat/filebeat.yml) |
| Jenkins Pipeline | [`cicd/Jenkinsfile`](cicd/Jenkinsfile) |
| Kubernetes Manifests | [`kubernetes/`](kubernetes/) |

---

**Author**: Automation Alchemy Team  
**Version**: 2.0  
**Last Updated**: December 2025  
**License**: MIT