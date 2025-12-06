#!/bin/bash
################################################################################
# Rollback Script - Revert to Previous Version
#
# Purpose: Quickly revert to the previous application version
#
# Usage: ./rollback.sh [version]
#        If no version specified, rolls back to 'previous'
#
################################################################################

set -e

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

PREVIOUS_VERSION="${1:-previous}"

APP_SERVER="192.168.56.11"
WEB1_SERVER="192.168.56.12"
WEB2_SERVER="192.168.56.13"
CICD_SERVER="192.168.56.16"

echo -e "${BLUE}========================================"
echo "Rolling back to version: ${PREVIOUS_VERSION}"
echo -e "========================================${NC}"
echo ""

# Check if rollback files exist on CI/CD server
print_info "Checking for backup images on CI/CD server..."
if ! ssh -o StrictHostKeyChecking=no devops@${CICD_SERVER} "[ -f /tmp/backend-${PREVIOUS_VERSION}.tar ] && [ -f /tmp/frontend-${PREVIOUS_VERSION}.tar ]"; then
    print_error "Rollback files not found on CI/CD server!"
    print_info "Looking for:"
    echo "  - devops@${CICD_SERVER}:/tmp/backend-${PREVIOUS_VERSION}.tar"
    echo "  - devops@${CICD_SERVER}:/tmp/frontend-${PREVIOUS_VERSION}.tar"
    print_info "Available backups:"
    ssh -o StrictHostKeyChecking=no devops@${CICD_SERVER} "ls -lh /tmp/*.tar 2>/dev/null || echo 'No backup files found'"
    exit 1
fi
print_status "Backup images found on CI/CD server"
echo ""

print_info "Starting rollback process..."
echo ""

# Download backup images from CI/CD server to local /tmp
print_info "Downloading backup images from CI/CD server..."
ssh -o StrictHostKeyChecking=no devops@${CICD_SERVER} "sudo chmod 644 /tmp/backend-${PREVIOUS_VERSION}.tar /tmp/frontend-${PREVIOUS_VERSION}.tar 2>/dev/null || true"
scp -o StrictHostKeyChecking=no devops@${CICD_SERVER}:/tmp/backend-${PREVIOUS_VERSION}.tar /tmp/
scp -o StrictHostKeyChecking=no devops@${CICD_SERVER}:/tmp/frontend-${PREVIOUS_VERSION}.tar /tmp/
print_status "Backup images downloaded"
echo ""

# Rollback backend
echo "Step 1: Rolling back backend on app server..."
scp -o StrictHostKeyChecking=no /tmp/backend-${PREVIOUS_VERSION}.tar devops@${APP_SERVER}:/tmp/
ssh -o StrictHostKeyChecking=no devops@${APP_SERVER} << EOF
    # Load the image and capture what was loaded
    LOADED_IMAGE=\$(docker load -i /tmp/backend-${PREVIOUS_VERSION}.tar 2>&1 | grep -o 'Loaded image: .*' | sed 's/Loaded image: //')
    docker stop backend-api || true
    docker rm backend-api || true
    
    # Tag the loaded image as latest
    docker tag \${LOADED_IMAGE} app-server:latest
    docker run -d --name backend-api --restart unless-stopped -p 5000:5000 -e SERVER_NAME=app app-server:latest
    rm /tmp/backend-${PREVIOUS_VERSION}.tar
EOF
print_status "Backend rolled back"
echo ""

# Rollback frontend on web1
echo "Step 2: Rolling back frontend on web1..."
scp -o StrictHostKeyChecking=no /tmp/frontend-${PREVIOUS_VERSION}.tar devops@${WEB1_SERVER}:/tmp/
ssh -o StrictHostKeyChecking=no devops@${WEB1_SERVER} << EOF
    # Load the image and capture what was loaded
    LOADED_IMAGE=\$(docker load -i /tmp/frontend-${PREVIOUS_VERSION}.tar 2>&1 | grep -o 'Loaded image: .*' | sed 's/Loaded image: //')
    docker stop frontend-app || true
    docker rm frontend-app || true
    
    # Tag the loaded image as latest
    docker tag \${LOADED_IMAGE} web-server:latest
    docker run -d --name frontend-app --restart unless-stopped -p 8080:8080 -e SERVER_NAME=web1 web-server:latest
    rm /tmp/frontend-${PREVIOUS_VERSION}.tar
EOF
print_status "Web1 rolled back"
echo ""

# Rollback frontend on web2
echo "Step 3: Rolling back frontend on web2..."
scp -o StrictHostKeyChecking=no /tmp/frontend-${PREVIOUS_VERSION}.tar devops@${WEB2_SERVER}:/tmp/
ssh -o StrictHostKeyChecking=no devops@${WEB2_SERVER} << EOF
    # Load the image and capture what was loaded
    LOADED_IMAGE=\$(docker load -i /tmp/frontend-${PREVIOUS_VERSION}.tar 2>&1 | grep -o 'Loaded image: .*' | sed 's/Loaded image: //')
    docker stop frontend-app || true
    docker rm frontend-app || true
    
    # Tag the loaded image as latest
    docker tag \${LOADED_IMAGE} web-server:latest
    docker run -d --name frontend-app --restart unless-stopped -p 8080:8080 -e SERVER_NAME=web2 web-server:latest
    rm /tmp/frontend-${PREVIOUS_VERSION}.tar
EOF
print_status "Web2 rolled back"
echo ""

# Verify rollback
echo "Step 4: Verifying rollback..."
sleep 5

if curl -sf http://${APP_SERVER}:5000/health > /dev/null; then
    print_status "Backend is healthy"
else
    print_error "Backend health check failed"
fi

if curl -sf http://${WEB1_SERVER}:8080/health > /dev/null; then
    print_status "Web1 is healthy"
else
    print_error "Web1 health check failed"
fi

if curl -sf http://${WEB2_SERVER}:8080/health > /dev/null; then
    print_status "Web2 is healthy"
else
    print_error "Web2 health check failed"
fi

echo ""
echo -e "${GREEN}=========================================="
echo "Rollback Complete!"
echo -e "==========================================${NC}"
echo ""
print_info "Application has been reverted to version: ${PREVIOUS_VERSION}"

exit 0
