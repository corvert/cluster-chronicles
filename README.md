# Automation Alchemy 🔮

Complete automated infrastructure deployment with CI/CD pipeline for a distributed web application.

## Overview

This project implements a fully automated DevOps infrastructure featuring:

- **6 Virtual Machines**: App server, 2 web servers, load balancer, backup server, CI/CD server
- **Containerization**: Docker containers for backend and frontend
- **Load Balancing**: Adaptive weighted load balancer with Nginx
- **VPN**: WireGuard mesh network for secure inter-VM communication
- **Backup System**: Automated weekly backups with restore capability
- **CI/CD Pipeline**: Jenkins-based continuous integration and deployment
- **Monitoring**: Netdata for real-time performance metrics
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

┌──────────────────┐  ┌──────────────────┐
│  Backup Server   │  │   CI/CD Server   │
│  192.168.56.15   │  │  Jenkins  :8080  │
└──────────────────┘  │  192.168.56.16   │
                      └──────────────────┘

        WireGuard VPN Mesh: 10.0.0.0/24
```

## Prerequisites

- **Linux host machine** (tested on Ubuntu 24.04)
- **Vagrant 2.3+** with libvirt provider
- **KVM/QEMU** virtualization
- **WireGuard** tools installed
- **Minimum Resources**: 10GB RAM, 50GB disk space
- **SSH key pair**: `~/.ssh/id_ed25519` (will be used for authentication)

### Install Prerequisites

```bash
# Install Vagrant and libvirt
sudo apt update
sudo apt install vagrant vagrant-libvirt qemu-kvm libvirt-daemon-system

# Install WireGuard
sudo apt install wireguard wireguard-tools

# Generate SSH key if you don't have one
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
```

## Quick Start (One-Click Deployment)

### 1. Set Up Environment Variables

First, create a `.env` file from the example:

```bash
cp .env.example .env
# Edit .env and set your DEVOPS_SUDO_PASS
```

Or export it directly:

```bash
export DEVOPS_SUDO_PASS='your-password'
```

### 2. Deploy Everything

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
2. ✅ Create and provision 6 VMs
3. ✅ Deploy backend and frontend applications
4. ✅ Configure backup system
5. ✅ Set up Jenkins CI/CD pipeline

**Estimated Time**: 
- First run (downloading base images): 30-90 minutes depending on internet speed and available RAM
- Subsequent runs (images cached): 15-30 minutes
- With 16GB RAM or less: 90-120 minutes (due to memory swapping)

**Note**: Deployment time varies significantly based on:
- Internet connection speed (downloading VM images and packages)
- **Available system RAM** (swapping to disk significantly slows provisioning)
- Host machine CPU and disk I/O performance
- Whether base images are already cached
- Other running applications consuming resources

**Performance Tips**:
- Close memory-intensive applications before deployment
- Ensure at least 4-6GB RAM is free before starting
- Monitor with `watch -n 5 'free -h'` during deployment
- First-time deployment may take longer due to package downloads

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

## Access Points

### Web Application
- **Load Balancer**: http://localhost:8080 or http://192.168.56.14
- **Backend API**: http://192.168.56.11:5000/metrics
- **Web Server 1**: http://192.168.56.12:8080
- **Web Server 2**: http://192.168.56.13:8080

### CI/CD Pipeline
- **Jenkins**: http://localhost:9090 or http://192.168.56.16:8080
- **Initial Password**: 
  ```bash
  vagrant ssh cicd -c "sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
  ```

### Monitoring (Netdata)
- **App Server**: http://192.168.56.11:19999
- **Web Server 1**: http://192.168.56.12:19999
- **Web Server 2**: http://192.168.56.13:19999
- **Load Balancer**: http://192.168.56.14:19999
- **Backup Server**: http://192.168.56.15:19999
- **CI/CD Server**: http://192.168.56.16:19999

## SSH Access

All VMs use the `devops` user with SSH key authentication:

```bash
ssh devops@192.168.56.11  # App server
ssh devops@192.168.56.12  # Web server 1
ssh devops@192.168.56.13  # Web server 2
ssh devops@192.168.56.14  # Load balancer
ssh devops@192.168.56.15  # Backup server
ssh devops@192.168.56.16  # CI/CD server
```

Or use Vagrant:

```bash
vagrant ssh app
vagrant ssh web1
vagrant ssh web2
vagrant ssh lb
vagrant ssh backup
vagrant ssh cicd
```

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
- ✅ **Deployment**: Automated deployment to all servers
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

### Manual Backup

```bash
vagrant ssh backup
sudo /opt/backup-scripts/backup_full.sh
```

### List Backups

```bash
vagrant ssh backup
ls -lh /backup/
```

### Restore from Backup

```bash
vagrant ssh backup
sudo /opt/backup-scripts/restore_full.sh latest all all
```

### Scheduled Backups

Automatic backups run every **Sunday at 2:00 AM**, keeping **4 weeks** of history.

## Testing

### Load Balancer Distribution

Test that load balancer distributes requests across web servers:

```bash
for i in {1..10}; do
  echo -n "Request $i: "
  curl -s -I http://192.168.56.14 | grep -i x-served-by
done
```

### API Health Checks

```bash
# Backend health
curl http://192.168.56.11:5000/health

# Frontend health
curl http://192.168.56.12:8080/health
curl http://192.168.56.13:8080/health

# Load balancer health
curl http://192.168.56.14/health
```

### Adaptive Load Balancing

Monitor adaptive load balancer adjusting weights:

```bash
vagrant ssh lb
sudo journalctl -u adaptive-lb -f
```

### Performance Testing

```bash
# Install Apache Bench
sudo apt install apache2-utils

# Run load test
ab -n 1000 -c 10 http://192.168.56.14/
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

## Technologies Used

- **Automation**: Vagrant, Bash scripting
- **Virtualization**: KVM/libvirt
- **Containerization**: Docker
- **Web Servers**: Nginx (load balancer), Flask (application)
- **CI/CD**: Jenkins with pipeline-as-code
- **VPN**: WireGuard
- **Monitoring**: Netdata
- **Security**: UFW, Fail2Ban, SSH hardening
- **Backup**: rsync, tar, cron

## Project Structure

```
automation-alchemy/
├── Vagrantfile                 # VM definitions and provisioning
├── README.md                   # This file
├── nginx_lb.conf               # Nginx load balancer configuration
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
├── scripts/                    # Deployment and automation scripts
│   ├── deploy_everything.sh    # One-click full deployment
│   ├── deploy_all.sh           # Deploy all application components
│   ├── deploy_backend.sh       # Deploy backend API
│   ├── deploy_frontend.sh      # Deploy frontend application
│   ├── deploy_backup.sh        # Configure backup system
│   ├── deploy_cicd.sh          # Set up CI/CD server
│   ├── generate_wireguard.sh   # Generate VPN configurations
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
- **Total VM Resources**: 10GB RAM, 6 vCPUs
- **Backup Time**: ~5 minutes (full system)
- **Restore Time**: ~10 minutes (full system)
- **Average Response Time**: <100ms

## Monitoring & Observability

Each server provides real-time metrics via Netdata:
- CPU usage and frequency
- Memory usage (total, used, available)
- Disk I/O and usage
- Network throughput
- Docker container stats
- System uptime and load
- Process information

## High Availability Features

- **Load Balancing**: Distributes traffic across 2 web servers
- **Adaptive Weighting**: Automatically adjusts based on server load
- **Health Checks**: Monitors server health and removes unhealthy nodes
- **Auto-restart**: Docker containers restart on failure
- **Backup & Restore**: Weekly automated backups with quick restore
- **Rollback**: Quick rollback to previous working version

---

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
| Netdata | all | 19999 | http://192.168.56.X:19999 |
| SSH | all | 22 | ssh devops@192.168.56.X |
| WireGuard | all | 51820 | VPN mesh network |
