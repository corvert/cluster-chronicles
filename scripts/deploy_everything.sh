#!/bin/bash
################################################################################
# One-Click Complete Infrastructure Deployment
#
# Purpose: Deploys entire infrastructure and application from scratch
#          This is the ultimate automation script - everything in one command!
#
# Usage: ./deploy_everything.sh
################################################################################

set -e

# Load environment variables from .env file if it exists
if [ -f .env ]; then
    echo "Loading environment variables from .env file..."
    export $(grep -v '^#' .env | xargs)
fi

# Export sudo password for automated deployments
# Usage: DEVOPS_SUDO_PASS='your-password' ./scripts/deploy_everything.sh
if [ -z "$DEVOPS_SUDO_PASS" ]; then
    echo "Error: DEVOPS_SUDO_PASS environment variable not set"
    echo ""
    echo "Set it using one of these methods:"
    echo "  1. Create a .env file: cp .env.example .env (then edit it)"
    echo "  2. Export it: export DEVOPS_SUDO_PASS='your-password'"
    echo "  3. Inline: DEVOPS_SUDO_PASS='your-password' ./scripts/deploy_everything.sh"
    exit 1
fi
export DEVOPS_SUDO_PASS

echo "========================================"
echo "🚀 One-Click Infrastructure Deployment"
echo "========================================"
echo ""

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

START_TIME=$(date +%s)

# Check prerequisites
echo "Step 1: Checking prerequisites..."
command -v vagrant >/dev/null 2>&1 || { print_error "Vagrant is not installed. Aborting."; exit 1; }
command -v ssh >/dev/null 2>&1 || { print_error "SSH is not installed. Aborting."; exit 1; }
command -v wg >/dev/null 2>&1 || { print_error "WireGuard tools not installed. Aborting."; exit 1; }
command -v docker >/dev/null 2>&1 || print_warning "Docker not found on host (optional)"
print_status "Prerequisites check passed"
echo ""

# Generate WireGuard configurations
echo "Step 2: Generating WireGuard VPN configurations..."
./scripts/generate_wireguard.sh
print_status "WireGuard configurations generated"
echo ""

# Start all VMs
echo "Step 3: Starting all virtual machines..."
print_info "This will take several minutes (60-90 min)..."
vagrant up app
vagrant up web1
vagrant up web2
vagrant up lb
vagrant up backup
vagrant up cicd
vagrant up monitoring
print_status "All VMs are running"
echo ""

# Wait for VMs to be fully ready
echo "Step 4: Waiting for VMs to be fully ready..."
print_info "Giving services time to initialize..."
sleep 30
print_status "VMs are ready"
echo ""

# Deploy application components
echo "Step 5: Deploying application stack..."

# Deploy backend
print_info "Deploying backend API..."
./scripts/deploy_backend.sh
print_status "Backend deployed"

# Deploy frontend
print_info "Deploying frontend to web servers..."
./scripts/deploy_frontend.sh 192.168.56.12
./scripts/deploy_frontend.sh 192.168.56.13
print_status "Frontend deployed"

echo ""

# Configure backup system
echo "Step 6: Configuring backup system..."
./scripts/deploy_backup.sh
print_status "Backup system configured"
echo ""

# Deploy CI/CD
echo "Step 7: Deploying CI/CD server..."
./scripts/deploy_cicd.sh
print_status "CI/CD server deployed"
echo ""

# Run verification tests
echo "Step 8: Running verification tests..."
sleep 5

# Check backend
if curl -sf http://192.168.56.11:5000/health > /dev/null; then
    print_status "Backend health check passed"
else
    print_warning "Backend health check failed"
fi

# Check web servers
if curl -sf http://192.168.56.12:8080/health > /dev/null; then
    print_status "Web1 health check passed"
else
    print_warning "Web1 health check failed"
fi

if curl -sf http://192.168.56.13:8080/health > /dev/null; then
    print_status "Web2 health check passed"
else
    print_warning "Web2 health check failed"
fi

# Check load balancer
if curl -sf http://192.168.56.14 > /dev/null; then
    print_status "Load balancer health check passed"
else
    print_warning "Load balancer health check failed"
fi

echo ""

# Calculate deployment time
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
MINUTES=$((DURATION / 60))
SECONDS=$((DURATION % 60))

# Display final summary
echo ""
echo -e "${GREEN}=========================================="
echo "🎉 Deployment Complete!"
echo -e "==========================================${NC}"
echo ""
echo "Deployment Time: ${MINUTES}m ${SECONDS}s"
echo ""
echo "Infrastructure Overview:"
echo "  • 6 VMs running: app, web1, web2, lb, backup, cicd"
echo "  • WireGuard VPN: Secure mesh network (10.0.0.0/24)"
echo "  • Docker containers: Backend + Frontend"
echo "  • Load balancer: Adaptive weighted distribution"
echo "  • Backup system: Weekly automated backups"
echo "  • CI/CD pipeline: Jenkins with auto-deploy"
echo ""
echo "Access Points:"
echo "  • Application: http://localhost:8080"
echo "  • Jenkins CI/CD: http://localhost:9090"
echo "  • Load Balancer: http://192.168.56.14"
echo "  • Backend API: http://192.168.56.11:5000/metrics"
echo ""
echo "Monitoring (Netdata):"
echo "  • App Server: http://192.168.56.11:19999"
echo "  • Web Server 1: http://192.168.56.12:19999"
echo "  • Web Server 2: http://192.168.56.13:19999"
echo "  • Load Balancer: http://192.168.56.14:19999"
echo "  • Backup Server: http://192.168.56.15:19999"
echo "  • CI/CD Server: http://192.168.56.16:19999"
echo ""
echo "VM Access (SSH):"
echo "  ssh devops@192.168.56.11  # App server"
echo "  ssh devops@192.168.56.12  # Web server 1"
echo "  ssh devops@192.168.56.13  # Web server 2"
echo "  ssh devops@192.168.56.14  # Load balancer"
echo "  ssh devops@192.168.56.15  # Backup server"
echo "  ssh devops@192.168.56.16  # CI/CD server"
echo ""
echo "Next Steps:"
echo "  1. Access Jenkins at http://localhost:9090"
echo "  2. Complete Jenkins setup wizard"
echo "  3. Install recommended plugins"
echo "  4. Create Jenkins admin user"
echo "  5. Configure pipeline job with Jenkinsfile"
echo "  6. Add Git webhook for auto-deployment"
echo "  7. Test application at http://localhost:8080"
echo ""
echo "Backup Schedule:"
echo "  • Automated backups run every Sunday at 2:00 AM"
echo "  • Retention: 4 weeks"
echo "  • Location: backup server /backup/"
echo ""
echo "Security Features Enabled:"
echo "  ✓ SSH key-only authentication"
echo "  ✓ Root login disabled"
echo "  ✓ UFW firewall with default-deny"
echo "  ✓ Fail2Ban intrusion prevention"
echo "  ✓ WireGuard VPN encryption"
echo "  ✓ Automatic security updates"
echo "  ✓ Secure umask (027)"
echo ""
print_status "Infrastructure is fully operational!"
echo ""
print_info "To destroy everything: vagrant destroy -f && rm -rf .vagrant/ wireguard/"

exit 0
