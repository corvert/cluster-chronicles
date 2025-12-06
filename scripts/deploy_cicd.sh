#!/bin/bash
################################################################################
# Deploy CI/CD Server with Jenkins
#
# Purpose: Initializes and configures Jenkins for automated CI/CD pipeline
#
################################################################################

set -e

# Color codes for better output visibility
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================"
echo "Deploying CI/CD Server"
echo -e "========================================${NC}"
echo ""

CICD_SERVER="192.168.56.16"
CICD_USER="devops"

DEVOPS_SUDO_PASS="${DEVOPS_SUDO_PASS:?set DEVOPS_SUDO_PASS before running}"

# Function to print status messages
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

# Check if CI/CD VM is running
echo "Step 1: Checking CI/CD server status..."
if ! vagrant status cicd | grep -q "running"; then
    print_warning "CI/CD server is not running. Starting VM..."
    vagrant up cicd
fi
print_status "CI/CD server is running"
echo ""

# Wait for Jenkins to be ready
echo "Step 2: Waiting for Jenkins to initialize..."
print_info "This may take a minute..."
MAX_WAIT=300
INTERVAL=15
elapsed=0
while ! ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${CICD_SERVER}" \
  "echo \"${DEVOPS_SUDO_PASS}\" | sudo -S systemctl is-active --quiet jenkins"; do
    sleep ${INTERVAL}
    elapsed=$((elapsed+INTERVAL))
    if [ "${elapsed}" -ge "${MAX_WAIT}" ]; then
        print_error "Jenkins still not active after ${MAX_WAIT}s"
        exit 1
    fi
    print_info "Jenkins still starting... (${elapsed}s)"
done
print_status "Jenkins is operational"

# Check Jenkins status
echo "Step 3: Checking Jenkins status..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${CICD_SERVER}" <<EOF
DEVOPS_SUDO_PASS="${DEVOPS_SUDO_PASS}"
echo "\$DEVOPS_SUDO_PASS" | sudo -S systemctl status jenkins | grep "active (running)" && echo "Jenkins is running!"
EOF
print_status "Jenkins is operational"
echo ""

# Configure SSH keys for deployment
echo "Step 4: Configuring SSH keys for deployment..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${CICD_SERVER}" <<EOF
DEVOPS_SUDO_PASS="${DEVOPS_SUDO_PASS}"

if ! echo "\$DEVOPS_SUDO_PASS" | sudo -S test -d /var/lib/jenkins/.ssh; then
    echo "\$DEVOPS_SUDO_PASS" | sudo -S mkdir -p /var/lib/jenkins/.ssh
    echo "\$DEVOPS_SUDO_PASS" | sudo -S chown jenkins:jenkins /var/lib/jenkins/.ssh
    echo "\$DEVOPS_SUDO_PASS" | sudo -S chmod 700 /var/lib/jenkins/.ssh
fi

if ! echo "\$DEVOPS_SUDO_PASS" | sudo -S test -f /var/lib/jenkins/.ssh/id_ed25519; then
    echo "\$DEVOPS_SUDO_PASS" | sudo -S su - jenkins -c "ssh-keygen -t ed25519 -f /var/lib/jenkins/.ssh/id_ed25519 -N '' -C 'jenkins@cicd'"
else
    echo "Jenkins SSH key already exists"
fi

echo "\$DEVOPS_SUDO_PASS" | sudo -S chmod 700 /var/lib/jenkins/.ssh
echo "\$DEVOPS_SUDO_PASS" | sudo -S chmod 600 /var/lib/jenkins/.ssh/id_ed25519 2>/dev/null || true
echo "\$DEVOPS_SUDO_PASS" | sudo -S chmod 644 /var/lib/jenkins/.ssh/id_ed25519.pub 2>/dev/null || true

if echo "\$DEVOPS_SUDO_PASS" | sudo -S test -f /var/lib/jenkins/.ssh/id_ed25519.pub; then
    echo "Jenkins SSH Public Key:"
    echo "\$DEVOPS_SUDO_PASS" | sudo -S cat /var/lib/jenkins/.ssh/id_ed25519.pub
else
    echo "ERROR: Jenkins public key not found!"
    exit 1
fi
EOF
print_status "SSH keys configured"
echo ""

# Distribute Jenkins SSH key to deployment targets
echo "Step 5: Distributing Jenkins SSH key to deployment targets..."
JENKINS_KEY=$(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${CICD_SERVER}" \
    "echo \"${DEVOPS_SUDO_PASS}\" | sudo -S cat /var/lib/jenkins/.ssh/id_ed25519.pub")

for target in app web1 web2; do
    TARGET_IP=$(grep "${target}:" ./Vagrantfile | grep -oP 'private_ip: "\K[^"]+' || echo "")
    if [ -z "$TARGET_IP" ]; then
        case $target in
            app) TARGET_IP="192.168.56.11";;
            web1) TARGET_IP="192.168.56.12";;
            web2) TARGET_IP="192.168.56.13";;
        esac
    fi

    print_info "Adding Jenkins key to ${target} (${TARGET_IP})..."
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${TARGET_IP}" <<EOF
if ! grep -q "jenkins@cicd" ~/.ssh/authorized_keys 2>/dev/null; then
    echo "${JENKINS_KEY}" >> ~/.ssh/authorized_keys
    chmod 600 ~/.ssh/authorized_keys
    echo "Jenkins key added to ${target}"
else
    echo "Jenkins key already present on ${target}"
fi
EOF
    print_status "Jenkins key added to ${target}"
done
echo ""

# Test SSH connectivity from Jenkins
echo "Step 6: Testing Jenkins SSH connectivity..."
print_info "Verifying Jenkins SSH key distribution..."
failed=0
for target in app web1 web2; do
    case $target in
        app) TARGET_IP="192.168.56.11";;
        web1) TARGET_IP="192.168.56.12";;
        web2) TARGET_IP="192.168.56.13";;
    esac

    if ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${TARGET_IP}" \
        "grep -q 'jenkins@cicd' ~/.ssh/authorized_keys 2>/dev/null"; then
        echo "✓ Jenkins key is authorized on ${target} (${TARGET_IP})"
    else
        echo "✗ Jenkins key not found on ${target} (${TARGET_IP})"
        failed=1
    fi
done

if [ $failed -eq 0 ]; then
    print_status "SSH keys are properly distributed to all targets"
    print_info "Note: Jenkins will SSH as jenkins user from within Jenkins pipeline jobs"
else
    print_warning "SSH key distribution incomplete."
fi
echo ""

# Copy Jenkins pipeline configuration
echo "Step 7: Setting up Jenkins pipeline configuration..."
if [ -d "./cicd" ]; then
    rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./cicd/ "${CICD_USER}@${CICD_SERVER}:/tmp/cicd-config/"
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${CICD_SERVER}" <<EOF
DEVOPS_SUDO_PASS="${DEVOPS_SUDO_PASS}"
echo "\$DEVOPS_SUDO_PASS" | sudo -S mkdir -p /var/lib/jenkins/jobs
echo "\$DEVOPS_SUDO_PASS" | sudo -S cp -r /tmp/cicd-config/ /var/lib/jenkins/jobs/
echo "\$DEVOPS_SUDO_PASS" | sudo -S chown -R jenkins:jenkins /var/lib/jenkins/jobs
EOF
    print_status "Pipeline configuration copied"
else
    print_warning "No ./cicd directory found. Skipping pipeline configuration."
fi
echo ""

# Get Jenkins initial password
echo "Step 8: Retrieving Jenkins initial admin password..."
JENKINS_PASSWORD=""
for i in {1..3}; do
    JENKINS_PASSWORD=$(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "${CICD_USER}@${CICD_SERVER}" \
        "echo \"${DEVOPS_SUDO_PASS}\" | sudo -S cat /var/lib/jenkins/secrets/initialAdminPassword 2>/dev/null" || echo "")
    if [ -n "$JENKINS_PASSWORD" ]; then
        break
    fi
    if [ $i -lt 3 ]; then
        print_info "Password file not ready yet, waiting... (attempt $i/3)"
        sleep 5
    fi
done

if [ -z "$JENKINS_PASSWORD" ]; then
    HTTP_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "http://${CICD_SERVER}:8080/login" 2>/dev/null || echo "000")
    if [ "$HTTP_RESPONSE" = "200" ]; then
        JENKINS_PASSWORD="Already configured - use existing credentials or reset via: sudo cat /var/lib/jenkins/users/admin_*/config.xml"
        print_info "Jenkins appears to be already configured (login page accessible)"
    else
        JENKINS_PASSWORD="Not available - Jenkins may still be initializing or already configured"
    fi
fi

echo ""
echo -e "${GREEN}=========================================="
echo "CI/CD Deployment Complete!"
echo -e "==========================================${NC}"
echo ""
echo "Jenkins Web Interface:"
echo "  • URL: http://192.168.56.16:8080"
echo "  • From host: http://localhost:9090"
echo ""
echo "Initial Admin Password:"
echo "  ${JENKINS_PASSWORD}"
echo ""
echo "Next Steps:"
echo "  1. Access Jenkins web interface"
echo "  2. Complete initial setup wizard"
echo "  3. Install recommended plugins"
echo "  4. Create admin user"
echo "  5. Configure pipeline job"
echo "  6. Add Git repository webhook (or enable Poll SCM)"
echo ""
print_status "CI/CD server is ready!"
print_status "Jenkins SSH keys are configured for all deployment targets"

exit 0