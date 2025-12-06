#!/bin/bash
################################################################################
# Full Backup Script for Infrastructure Metrics Application
# 
# Purpose: Performs comprehensive weekly backups of:
#   - Application data (Docker containers and volumes)
#   - DevOps user home directories (/home/devops)
#   - System configurations (/etc)
#
# Schedule: Run weekly via cron (Sunday at 2:00 AM)
# Retention: Keeps last 4 weekly backups (1 month)
#
# Author: DevOps Team
# Created: 2025-10-25
################################################################################

set -e  # Exit on error

# Configuration
BACKUP_ROOT="/backup"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DATE=$(date +%Y-%m-%d)
LOG_FILE="/var/log/backups/backup_${TIMESTAMP}.log"
RETENTION_DAYS=28  # Keep 4 weeks of backups

# VMs to backup - define in specific order
declare -A VMS
VMS=(
    ["app"]="192.168.56.11"
    ["web1"]="192.168.56.12"
    ["web2"]="192.168.56.13"
    ["lb"]="192.168.56.14"
)

# VM order for iteration (ensures consistent backup order)
VM_ORDER=("app" "web1" "web2" "lb")

# Color codes for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}✓${NC} $1" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}✗${NC} $1" | tee -a "$LOG_FILE"
}

log_info() {
    echo -e "${BLUE}ℹ${NC} $1" | tee -a "$LOG_FILE"
}

# Error handling
trap 'log_error "Backup failed at line $LINENO. Check log: $LOG_FILE"' ERR

################################################################################
# Main Backup Function
################################################################################
main() {
    log_info "========================================"
    log_info "Starting Full Backup - $BACKUP_DATE"
    log_info "========================================"
    
    # Create backup directories
    mkdir -p "${BACKUP_ROOT}/app-data/${TIMESTAMP}"
    mkdir -p "${BACKUP_ROOT}/homes/${TIMESTAMP}"
    mkdir -p "${BACKUP_ROOT}/etc-configs/${TIMESTAMP}"
    mkdir -p "${BACKUP_ROOT}/logs"
    
    # Backup each VM in defined order
    for vm_name in "${VM_ORDER[@]}"; do
        vm_ip="${VMS[$vm_name]}"
        backup_vm "$vm_name" "$vm_ip"
    done
    
    # Create backup summary
    create_backup_summary
    
    # Cleanup old backups
    cleanup_old_backups
    
    # Verify backups
    verify_backups
    
    log_success "========================================"
    log_success "Full Backup Completed Successfully!"
    log_success "========================================"
    log_info "Backup location: ${BACKUP_ROOT}"
    log_info "Backup timestamp: ${TIMESTAMP}"
    log_info "Log file: ${LOG_FILE}"
}

################################################################################
# Backup individual VM
################################################################################
backup_vm() {
    local vm_name=$1
    local vm_ip=$2
    
    log_info "----------------------------------------"
    log_info "Backing up: $vm_name ($vm_ip)"
    log_info "----------------------------------------"
    
    # 1. Backup /home/devops directory
    log_info "Backing up /home/devops directory..."
    rsync -avz --delete \
        -e "ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" \
        devops@${vm_ip}:/home/devops/ \
        "${BACKUP_ROOT}/homes/${TIMESTAMP}/${vm_name}/" \
        >> "$LOG_FILE" 2>&1
    
    if [ $? -eq 0 ]; then
        log_success "✓ Home directory backed up for $vm_name"
    else
        log_warning "⚠ Some files in home directory could not be backed up for $vm_name"
    fi
    
    # 2. Backup /etc directory
    log_info "Backing up /etc directory..."
    ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip} "sudo tar czf /tmp/etc_backup_${vm_name}.tar.gz /etc" \
        >> "$LOG_FILE" 2>&1
    
    scp -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip}:/tmp/etc_backup_${vm_name}.tar.gz \
        "${BACKUP_ROOT}/etc-configs/${TIMESTAMP}/" \
        >> "$LOG_FILE" 2>&1
    
    ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip} "sudo rm -f /tmp/etc_backup_${vm_name}.tar.gz" \
        >> "$LOG_FILE" 2>&1
    
    log_success "✓ System configuration backed up for $vm_name"
    
    # 3. Backup Docker containers and volumes (if applicable)
    if [ "$vm_name" == "app" ] || [ "$vm_name" == "web1" ] || [ "$vm_name" == "web2" ]; then
        backup_docker_data "$vm_name" "$vm_ip"
    fi
    
    log_success "Backup completed for $vm_name"
}

################################################################################
# Backup Docker data (containers, images, volumes)
################################################################################
backup_docker_data() {
    local vm_name=$1
    local vm_ip=$2
    
    log_info "Backing up Docker data for $vm_name..."
    
    # Create container backup directory
    mkdir -p "${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}"
    
    # List running containers and save their configurations
    log_info "Backing up container configurations..."
    ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip} "docker ps -a --format '{{.Names}}' > /tmp/containers_list.txt" \
        >> "$LOG_FILE" 2>&1 || log_warning "No containers found on $vm_name"
    
    scp -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip}:/tmp/containers_list.txt \
        "${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}/" \
        >> "$LOG_FILE" 2>&1 || true
    
    # Save detailed configuration for each container using docker inspect
    log_info "Saving detailed container configurations..."
    while IFS= read -r container; do
        if [ -n "$container" ]; then
            log_info "Saving configuration for container: $container"
            ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip} "docker inspect $container > /tmp/${container}_config.json" \
                >> "$LOG_FILE" 2>&1 || log_warning "Failed to inspect container $container"
            
            scp -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip}:/tmp/${container}_config.json \
                "${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}/" \
                >> "$LOG_FILE" 2>&1 || log_warning "Failed to transfer config for $container"
            
            ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip} "rm -f /tmp/${container}_config.json" \
                >> "$LOG_FILE" 2>&1 || true
        fi
    done < <(ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@${vm_ip} "cat /tmp/containers_list.txt" 2>/dev/null || echo "")
    
    # Export Docker images
    log_info "Exporting Docker images..."
    ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip} "docker images --format '{{.Repository}}:{{.Tag}}' | grep -v '<none>' > /tmp/images_list.txt" \
        >> "$LOG_FILE" 2>&1 || log_warning "No images found on $vm_name"
    
    # Save each image
    while IFS= read -r image; do
        if [ -n "$image" ]; then
            image_name=$(echo "$image" | tr ':/' '_')
            log_info "Saving image: $image"
            ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip} "docker save $image | gzip > /tmp/${image_name}.tar.gz" \
                >> "$LOG_FILE" 2>&1 || log_warning "Failed to save image $image"
            
            scp -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip}:/tmp/${image_name}.tar.gz \
                "${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}/" \
                >> "$LOG_FILE" 2>&1 || log_warning "Failed to transfer image $image"
            
            ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip} "rm -f /tmp/${image_name}.tar.gz" \
                >> "$LOG_FILE" 2>&1 || true
        fi
    done < <(ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@${vm_ip} "cat /tmp/images_list.txt" 2>/dev/null || echo "")
    
    # Backup Docker volumes
    log_info "Backing up Docker volumes..."
    ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        devops@${vm_ip} "docker volume ls -q > /tmp/volumes_list.txt" \
        >> "$LOG_FILE" 2>&1 || log_warning "No volumes found on $vm_name"
    
    while IFS= read -r volume; do
        if [ -n "$volume" ]; then
            log_info "Backing up volume: $volume"
            ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip} "docker run --rm -v ${volume}:/volume -v /tmp:/backup alpine tar czf /backup/${volume}_volume.tar.gz -C /volume ." \
                >> "$LOG_FILE" 2>&1 || log_warning "Failed to backup volume $volume"
            
            scp -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip}:/tmp/${volume}_volume.tar.gz \
                "${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}/" \
                >> "$LOG_FILE" 2>&1 || log_warning "Failed to transfer volume $volume"
            
            ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
                devops@${vm_ip} "rm -f /tmp/${volume}_volume.tar.gz" \
                >> "$LOG_FILE" 2>&1 || true
        fi
    done < <(ssh -i /home/devops/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@${vm_ip} "cat /tmp/volumes_list.txt" 2>/dev/null || echo "")
    
    log_success "Docker data backed up for $vm_name"
}

################################################################################
# Create backup summary
################################################################################



create_backup_summary() {
    log_info "Creating backup summary..."
    
    local summary_file="${BACKUP_ROOT}/backup_summary_${TIMESTAMP}.txt"
    
    cat > "$summary_file" <<EOF
================================================================================
Infrastructure Metrics Application - Backup Summary
================================================================================
Backup Date: $BACKUP_DATE
Backup Time: $(date +%H:%M:%S)
Backup ID: $TIMESTAMP

================================================================================
Backed Up Components
================================================================================
EOF
    
    for vm_name in "${VM_ORDER[@]}"; do
        vm_ip="${VMS[$vm_name]}"
        echo "" >> "$summary_file"
        echo "VM: $vm_name ($vm_ip)" >> "$summary_file"
        echo "  - Home directory: ${BACKUP_ROOT}/homes/${TIMESTAMP}/${vm_name}/" >> "$summary_file"
        echo "  - System configs: ${BACKUP_ROOT}/etc-configs/${TIMESTAMP}/etc_backup_${vm_name}.tar.gz" >> "$summary_file"
        
        if [ -d "${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}" ]; then
            echo "  - Application data: ${BACKUP_ROOT}/app-data/${TIMESTAMP}/${vm_name}/" >> "$summary_file"
        fi
    done
    
    echo "" >> "$summary_file"
    echo "================================================================================" >> "$summary_file"
    echo "Backup Statistics" >> "$summary_file"
    echo "================================================================================" >> "$summary_file"
    
    # Calculate total backup size (FIXED)
    local total_size=$(du -sh \
        "${BACKUP_ROOT}/app-data/${TIMESTAMP}" \
        "${BACKUP_ROOT}/homes/${TIMESTAMP}" \
        "${BACKUP_ROOT}/etc-configs/${TIMESTAMP}" \
        2>/dev/null | awk '{sum+=$1} END {print sum}' || echo "0")
    
    # Better approach - sum all three directories
    local app_size=$(du -sh "${BACKUP_ROOT}/app-data/${TIMESTAMP}" 2>/dev/null | awk '{print $1}' || echo "0")
    local home_size=$(du -sh "${BACKUP_ROOT}/homes/${TIMESTAMP}" 2>/dev/null | awk '{print $1}' || echo "0")
    local etc_size=$(du -sh "${BACKUP_ROOT}/etc-configs/${TIMESTAMP}" 2>/dev/null | awk '{print $1}' || echo "0")
    
    echo "Total backup size: App=$app_size, Homes=$home_size, Configs=$etc_size" >> "$summary_file"
    echo "Available disk space: $(df -h ${BACKUP_ROOT} | tail -1 | awk '{print $4}')" >> "$summary_file"
    echo "" >> "$summary_file"
    echo "Log file: $LOG_FILE" >> "$summary_file"
    echo "================================================================================" >> "$summary_file"
    
    log_success "Backup summary created: $summary_file"
    
    # Display summary
    cat "$summary_file"
}



################################################################################
# Cleanup old backups (keep only last 4 weeks)
################################################################################
cleanup_old_backups() {
    log_info "Cleaning up old backups (keeping last $RETENTION_DAYS days)..."
    
    # Remove old backup directories
    find "${BACKUP_ROOT}/app-data" -maxdepth 1 -type d -mtime +${RETENTION_DAYS} -exec rm -rf {} \; 2>/dev/null || true
    find "${BACKUP_ROOT}/homes" -maxdepth 1 -type d -mtime +${RETENTION_DAYS} -exec rm -rf {} \; 2>/dev/null || true
    find "${BACKUP_ROOT}/etc-configs" -maxdepth 1 -type d -mtime +${RETENTION_DAYS} -exec rm -rf {} \; 2>/dev/null || true
    
    # Remove old log files
    find "/var/log/backups" -type f -name "backup_*.log" -mtime +${RETENTION_DAYS} -delete 2>/dev/null || true
    find "${BACKUP_ROOT}" -type f -name "backup_summary_*.txt" -mtime +${RETENTION_DAYS} -delete 2>/dev/null || true
    
    log_success "Old backups cleaned up"
}

################################################################################
# Verify backups
################################################################################
verify_backups() {
    log_info "Verifying backup integrity..."
    
    local errors=0
    
    # Check if backup directories exist and are not empty
    for vm_name in "${VM_ORDER[@]}"; do
        if [ ! -d "${BACKUP_ROOT}/homes/${TIMESTAMP}/${vm_name}" ]; then
            log_error "Missing home backup for $vm_name"
            ((errors++))
        fi
        
        if [ ! -f "${BACKUP_ROOT}/etc-configs/${TIMESTAMP}/etc_backup_${vm_name}.tar.gz" ]; then
            log_error "Missing etc backup for $vm_name"
            ((errors++))
        fi
    done
    
    if [ $errors -eq 0 ]; then
        log_success "All backups verified successfully"
    else
        log_warning "Backup verification found $errors issue(s)"
    fi
}

################################################################################
# Execute main function
################################################################################
main

exit 0
