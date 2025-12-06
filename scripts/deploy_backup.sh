#!/bin/bash
################################################################################
# Deploy Backup Server
#
# Purpose: Initializes and configures the backup server for automated backups
#
################################################################################

set -e

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================"
echo "Deploying Backup Server"
echo -e "========================================${NC}"
echo ""

# Configuration
BACKUP_SERVER="192.168.56.15"
BACKUP_USER="devops"
VAGRANT_KEY=".vagrant/machines/app/libvirt/private_key"

# Function to print status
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

# Check if backup VM is running
echo "Step 1: Checking backup server status..."
if ! vagrant status backup | grep -q "running"; then
    print_warning "Backup server is not running. Starting VM..."
    vagrant up backup
fi
print_status "Backup server is running"
echo ""

# Sync backup scripts to the server
echo "Step 2: Syncing backup scripts..."
rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./backup/scripts/ ${BACKUP_USER}@${BACKUP_SERVER}:/tmp/backup-scripts/
print_status "Scripts synced successfully"
echo ""

# Copy scripts to proper location and set permissions
echo "Step 3: Installing backup scripts..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${BACKUP_SERVER} << 'EOF'
    # Copy scripts to /opt
    sudo mkdir -p /opt/backup-scripts
    sudo cp -r /tmp/backup-scripts/* /opt/backup-scripts/
    sudo chown -R devops:devops /opt/backup-scripts
    sudo chmod 750 /opt/backup-scripts
    sudo chmod 750 /opt/backup-scripts/*.sh
    
    # Cleanup temp directory
    rm -rf /tmp/backup-scripts
    
    echo "Scripts installed to /opt/backup-scripts/"
EOF
print_status "Backup scripts installed"
echo ""

# Setup SSH key for passwordless access to other VMs
echo "Step 4: Configuring SSH access..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${BACKUP_SERVER} << 'EOF'
    # Generate SSH key if it doesn't exist
    if [ ! -f ~/.ssh/id_ed25519 ]; then
        ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -C "backup-server"
        echo "SSH key generated"
    else
        echo "SSH key already exists"
    fi
    
    # Display public key for manual distribution
    echo ""
    echo "=========================================="
    echo "Backup Server SSH Public Key:"
    echo "=========================================="
    cat ~/.ssh/id_ed25519.pub
    echo "=========================================="
    echo ""
EOF
print_status "SSH key configured"
echo ""

# Distribute SSH key to all VMs
echo "Step 5: Distributing SSH key to all VMs..."
print_info "Getting backup server public key..."

BACKUP_SSH_KEY=$(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${BACKUP_SERVER} "cat ~/.ssh/id_ed25519.pub")

declare -A VMS=(
    ["app"]="192.168.56.11"
    ["web1"]="192.168.56.12"
    ["web2"]="192.168.56.13"
    ["lb"]="192.168.56.14"
)

for vm_name in "${!VMS[@]}"; do
    vm_ip="${VMS[$vm_name]}"
    print_info "Adding backup server key to $vm_name ($vm_ip)..."
    
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${vm_ip} << EOF
        # Add backup server's public key to authorized_keys
        mkdir -p ~/.ssh
        chmod 700 ~/.ssh
        touch ~/.ssh/authorized_keys
        chmod 600 ~/.ssh/authorized_keys
        
        # Add key if not already present
        if ! grep -q "${BACKUP_SSH_KEY}" ~/.ssh/authorized_keys; then
            echo "${BACKUP_SSH_KEY}" >> ~/.ssh/authorized_keys
            echo "Key added to $vm_name"
        else
            echo "Key already exists on $vm_name"
        fi
EOF
    print_status "SSH access configured for $vm_name"
done
echo ""

# Configure passwordless sudo for backup commands on target VMs
echo "Step 6: Configuring passwordless sudo for backup and restore commands..."
for vm_name in "${!VMS[@]}"; do
    vm_ip="${VMS[$vm_name]}"
    print_info "Configuring sudo permissions on $vm_name ($vm_ip)..."
    
    # Get the vagrant SSH key for this VM
    VM_VAGRANT_KEY=".vagrant/machines/${vm_name}/libvirt/private_key"
    
    # Use vagrant user (which has passwordless sudo) to configure devops user
    ssh -i "$VM_VAGRANT_KEY" -o StrictHostKeyChecking=no vagrant@${vm_ip} << 'EOF'
        # Create sudoers file for backup and restore commands
        echo "Creating sudoers configuration for backup and restore operations..."
        
        # Create temporary sudoers file with comprehensive backup/restore permissions
        cat > /tmp/devops-backup << 'SUDOERS'
# Allow devops user to run specific backup-related commands without password
# This is required for automated backups from the backup server

# Backup /etc directory
devops ALL=(ALL) NOPASSWD: /bin/tar czf /tmp/etc_backup_*.tar.gz /etc
devops ALL=(ALL) NOPASSWD: /bin/tar czf /tmp/etc_pre_restore.tar.gz /etc
devops ALL=(ALL) NOPASSWD: /bin/tar czf /tmp/home_devops_pre_restore.tar.gz *

# Restore /etc directory - wildcards for various extraction patterns
devops ALL=(ALL) NOPASSWD: /bin/tar xzf /tmp/etc_restore.tar.gz *
devops ALL=(ALL) NOPASSWD: /bin/mkdir -p /tmp/etc_restore
devops ALL=(ALL) NOPASSWD: /bin/rsync * /etc/

# Fix permissions after restore
devops ALL=(ALL) NOPASSWD: /bin/chown -R devops\:devops /home/devops
devops ALL=(ALL) NOPASSWD: /bin/chmod 700 /home/devops/.ssh

# Cleanup temporary files and directories
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/etc_backup_*.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/etc_restore.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/etc_pre_restore.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/home_devops_pre_restore.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/*.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -rf /tmp/etc_restore
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/containers_list.txt
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/images_list.txt
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/volumes_list.txt
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/*_volume.tar.gz
SUDOERS
        
        # Install sudoers file
        sudo cp /tmp/devops-backup /etc/sudoers.d/devops-backup
        sudo chmod 0440 /etc/sudoers.d/devops-backup
        sudo chown root:root /etc/sudoers.d/devops-backup
        rm /tmp/devops-backup
        
        echo "Sudoers configuration installed successfully"
        
        # Verify the sudoers file was installed correctly
        if sudo -u devops sudo -n -l | grep -q NOPASSWD; then
            echo "✓ Sudoers configuration verified - devops user has NOPASSWD access"
        else
            echo "⚠ Warning: Could not verify sudoers configuration"
        fi
EOF
    
    if [ $? -eq 0 ]; then
        print_status "Sudo permissions configured for $vm_name (backup + restore enabled)"
    else
        print_error "Failed to configure sudo permissions on $vm_name - manual configuration may be required"
    fi
done
echo ""

# Test SSH connectivity from backup server to all VMs
echo "Step 7: Testing SSH connectivity..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${BACKUP_SERVER} << 'EOF'
    declare -A VMS=(
        ["app"]="192.168.56.11"
        ["web1"]="192.168.56.12"
        ["web2"]="192.168.56.13"
        ["lb"]="192.168.56.14"
    )
    
    echo "Testing passwordless SSH access..."
    for vm_name in "${!VMS[@]}"; do
        vm_ip="${VMS[$vm_name]}"
        if ssh -o StrictHostKeyChecking=no -o BatchMode=yes -o ConnectTimeout=5 devops@${vm_ip} "echo Connection successful" 2>/dev/null; then
            echo "  ✓ $vm_name ($vm_ip): OK"
        else
            echo "  ✗ $vm_name ($vm_ip): FAILED"
        fi
    done
EOF
print_status "SSH connectivity tested"
echo ""

# Setup cron job for weekly backups
echo "Step 8: Setting up weekly backup schedule..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${BACKUP_SERVER} << 'EOF'
    /opt/backup-scripts/setup_cron.sh
EOF
print_status "Weekly backup schedule configured"
echo ""

# Verify backup directories
echo "Step 9: Verifying backup directories..."
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ${BACKUP_USER}@${BACKUP_SERVER} << 'EOF'
    echo "Backup directories:"
    ls -la /backup/
    echo ""
    echo "Disk space:"
    df -h /backup
EOF
print_status "Backup directories verified"
echo ""

# Summary
echo -e "${BLUE}========================================"
echo "Backup Server Deployment Complete!"
echo -e "========================================${NC}"
echo ""
echo -e "${GREEN}Configuration Summary:${NC}"
echo "  Server IP: $BACKUP_SERVER"
echo "  Backup Location: /backup/"
echo "  Schedule: Every Sunday at 2:00 AM"
echo "  Retention: 28 days (4 weeks)"
echo ""
echo -e "${GREEN}What gets backed up:${NC}"
echo "  ✓ Application data (Docker containers, images, volumes)"
echo "  ✓ DevOps home directories (/home/devops)"
echo "  ✓ System configurations (/etc)"
echo ""
echo -e "${GREEN}Testing the backup:${NC}"
echo "  SSH to backup server: ssh ${BACKUP_USER}@${BACKUP_SERVER}"
echo "  Run test backup:      sudo /opt/backup-scripts/test_backup.sh"
echo "  List backups:         ls -la /backup/"
echo ""
echo -e "${GREEN}Restore data:${NC}"
echo "  View available backups:  /opt/backup-scripts/restore_full.sh"
echo "  Restore latest:          sudo /opt/backup-scripts/restore_full.sh latest all all"
echo "  Restore specific VM:     sudo /opt/backup-scripts/restore_full.sh latest app all"
echo ""
echo -e "${YELLOW}Important Notes:${NC}"
echo "  1. First backup will run on Sunday at 2:00 AM"
echo "  2. Backups are kept for 4 weeks (28 days)"
echo "  3. Monitor logs in /var/log/backups/"
echo "  4. Test restore procedure regularly"
echo ""
print_status "Backup system is ready!"

exit 0
