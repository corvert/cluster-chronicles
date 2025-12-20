#!/bin/bash
################################################################################
# Cleanup SSH Known Hosts
#
# Purpose: Remove old SSH host keys from ~/.ssh/known_hosts after VM recreation
# Usage: Run this after 'vagrant destroy' and 'vagrant up' to clear stale keys
#
################################################################################

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================"
echo "Cleaning up SSH known hosts"
echo -e "========================================${NC}"
echo ""

# List of all VM IPs in the infrastructure
VM_IPS=(
    "192.168.56.11"  # app-server
    "192.168.56.12"  # web1-server
    "192.168.56.13"  # web2-server
    "192.168.56.14"  # load-balancer
    "192.168.56.15"  # backup-server
    "192.168.56.16" # cicd-server   
    "192.168.56.17"   
)

KNOWN_HOSTS_FILE="$HOME/.ssh/known_hosts"

if [ ! -f "$KNOWN_HOSTS_FILE" ]; then
    echo -e "${YELLOW}⚠${NC} No known_hosts file found at $KNOWN_HOSTS_FILE"
    echo "Nothing to clean up."
    exit 0
fi

echo "Removing old SSH host keys from $KNOWN_HOSTS_FILE..."
echo ""

for ip in "${VM_IPS[@]}"; do
    # Always try to remove, ssh-keygen will handle if entry doesn't exist
    if ssh-keygen -R "$ip" > /dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} Removed old key(s) for $ip"
    else
        echo -e "  $ip - no entry found (already clean)"
    fi
done

echo ""
echo -e "${GREEN}========================================"
echo "SSH known hosts cleanup complete!"
echo -e "========================================${NC}"
echo ""
echo "You can now SSH to VMs without host key conflicts."
echo "Tip: All deployment scripts use StrictHostKeyChecking=no to avoid this issue."
echo ""
