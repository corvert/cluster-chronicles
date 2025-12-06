#!/bin/bash
################################################################################
# Restore Script for Infrastructure Metrics Application
#
# Purpose: Restores backed up data to VMs:
#   - Application data (Docker containers and volumes)
#   - DevOps user home directories (/home/devops)
#   - System configurations (/etc)
#
# Usage: ./restore_full.sh [TIMESTAMP] [VM_NAME] [TYPE]
#   TIMESTAMP: Backup timestamp (e.g., 20251025_020000) or 'latest'
#   VM_NAME: Specific VM to restore (app/web1/web2/lb) or 'all'
#   TYPE: Data type to restore (home/etc/docker/all)
#
# Examples:
#   ./restore_full.sh latest all all          # Restore everything from latest backup
#   ./restore_full.sh 20251025_020000 app all # Restore all data for app server
#   ./restore_full.sh latest web1 home        # Restore only home directory for web1
#
# Author: DevOps Team
# Created: 2025-10-25
################################################################################

# Note: Not using 'set -e' to allow graceful error handling
# Errors are handled explicitly in each function

# Configuration
BACKUP_ROOT="/backup"
LOG_FILE="/var/log/backups/restore_$(date +%Y%m%d_%H%M%S).log"
FORCE_MODE=false
SSH_KEY="/home/devops/.ssh/id_ed25519"
SSH_OPTS="-i ${SSH_KEY} -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"

# VMs configuration - define in specific order
declare -A VMS
VMS=(
    ["app"]="192.168.56.11"
    ["web1"]="192.168.56.12"
    ["web2"]="192.168.56.13"
    ["lb"]="192.168.56.14"
)

# VM order for iteration (ensures consistent restore order)
VM_ORDER=("app" "web1" "web2" "lb")

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Logging functions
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

################################################################################
# Display usage information
################################################################################
usage() {
    cat <<EOF
Usage: $0 [OPTIONS] [TIMESTAMP] [VM_NAME] [TYPE]

Arguments:
  TIMESTAMP  Backup timestamp (e.g., 20251025_020000) or 'latest' for most recent backup
  VM_NAME    VM to restore: app, web1, web2, lb, or 'all'
  TYPE       Data type: home, etc, docker, or 'all'

Options:
  -f, --force    Force restore without interactive confirmations (useful for automation)

Examples:
  $0 latest all all                    # Restore everything from latest backup
  $0 -f latest all all                 # Restore everything without prompts
  $0 20251025_020000 app all          # Restore all data for app server
  $0 latest web1 home                 # Restore only home directory for web1
  $0 --force latest app docker        # Restore only Docker data for app server

Available backups:
EOF
    list_available_backups
    exit 1
}

################################################################################
# List available backups
################################################################################
list_available_backups() {
    log_info "Available backups:"
    if [ -d "${BACKUP_ROOT}/homes" ]; then
        ls -dt ${BACKUP_ROOT}/homes/*/ 2>/dev/null | head -10 | while read dir; do
            timestamp=$(basename "$dir")
            size=$(du -sh "$dir" 2>/dev/null | awk '{print $1}')
            echo "  - $timestamp (Size: $size)"
        done
    else
        echo "  No backups found"
    fi
}

################################################################################
# Get latest backup timestamp
################################################################################
get_latest_backup() {
    ls -dt ${BACKUP_ROOT}/homes/*/ 2>/dev/null | head -1 | xargs basename 2>/dev/null || echo ""
}

################################################################################
# Validate backup exists
################################################################################
validate_backup() {
    local timestamp=$1
    
    if [ ! -d "${BACKUP_ROOT}/homes/${timestamp}" ]; then
        log_error "Backup not found: ${timestamp}"
        log_info "Available backups:"
        list_available_backups
        exit 1
    fi
    
    log_success "Backup found: ${timestamp}"
}

################################################################################
# Restore home directory
################################################################################
restore_home() {
    local vm_name=$1
    local vm_ip=$2
    local timestamp=$3
    
    local backup_path="${BACKUP_ROOT}/homes/${timestamp}/${vm_name}"
    
    if [ ! -d "$backup_path" ]; then
        log_warning "No home backup found for $vm_name at $timestamp"
        return 1
    fi
    
    log_info "Restoring /home/devops for $vm_name..."
    
    # Create backup of current home directory before restore
    log_info "Creating backup of current home directory..."
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "tar czf /tmp/home_devops_pre_restore.tar.gz -C /home/devops . 2>/dev/null || true" \
        >> "$LOG_FILE" 2>&1
    
    # Restore home directory
    rsync -avz --delete \
        -e "ssh ${SSH_OPTS}" \
        "${backup_path}/" \
        devops@${vm_ip}:/home/devops/ \
        >> "$LOG_FILE" 2>&1
    
    if [ $? -eq 0 ]; then
        log_success "Home directory restored for $vm_name"
        
        # Fix permissions
        ssh ${SSH_OPTS} \
            devops@${vm_ip} "sudo chown -R devops:devops /home/devops && chmod 700 /home/devops/.ssh 2>/dev/null || true" \
            >> "$LOG_FILE" 2>&1
        
        log_success "Permissions fixed for $vm_name"
        return 0
    else
        log_error "Failed to restore home directory for $vm_name"
        return 1
    fi
}

################################################################################
# Restore /etc directory
################################################################################
restore_etc() {
    local vm_name=$1
    local vm_ip=$2
    local timestamp=$3
    
    local backup_file="${BACKUP_ROOT}/etc-configs/${timestamp}/etc_backup_${vm_name}.tar.gz"
    
    if [ ! -f "$backup_file" ]; then
        log_warning "No etc backup found for $vm_name at $timestamp"
        return 1
    fi
    
    log_info "Restoring /etc directory for $vm_name (excluding system-critical files)..."
    
    # Create backup of current /etc before restore
    log_info "Creating backup of current /etc directory..."
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "sudo tar czf /tmp/etc_pre_restore.tar.gz /etc 2>/dev/null || true" \
        >> "$LOG_FILE" 2>&1
    
    # Copy backup file to target VM
    scp ${SSH_OPTS} \
        "$backup_file" \
        devops@${vm_ip}:/tmp/etc_restore.tar.gz \
        >> "$LOG_FILE" 2>&1
    
    # Extract backup (this will overwrite /etc)
    if [ "$FORCE_MODE" = false ]; then
        log_warning "This will restore application configuration files."
        log_info "System-critical files (SSH, network configs) will be preserved."
        read -p "Continue with /etc restore for $vm_name? (yes/no): " confirm
        
        if [ "$confirm" != "yes" ]; then
            log_info "Skipping /etc restore for $vm_name"
            return 0
        fi
    else
        log_info "Force mode enabled - proceeding with /etc restore for $vm_name"
    fi
    
    # Extract to temporary directory first
    log_info "Extracting backup to temporary directory..."
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "sudo mkdir -p /tmp/etc_restore" \
        >> "$LOG_FILE" 2>&1
    
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "sudo tar xzf /tmp/etc_restore.tar.gz -C /tmp/etc_restore 2>&1" \
        >> "$LOG_FILE" 2>&1
    
    if [ $? -ne 0 ]; then
        log_error "Failed to extract backup archive for $vm_name"
        ssh ${SSH_OPTS} devops@${vm_ip} "sudo rm -rf /tmp/etc_restore /tmp/etc_restore.tar.gz" >> "$LOG_FILE" 2>&1
        return 1
    fi
    
    # Restore only application-related configs, excluding system-critical files
    log_info "Restoring application configurations (preserving system files)..."
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "sudo rsync -av \
            --exclude='ssh/' \
            --exclude='network/' \
            --exclude='netplan/' \
            --exclude='systemd/network/' \
            --exclude='hostname' \
            --exclude='hosts' \
            --exclude='machine-id' \
            --exclude='fstab' \
            --exclude='crypttab' \
            --exclude='shadow' \
            --exclude='shadow-' \
            --exclude='gshadow' \
            --exclude='gshadow-' \
            /tmp/etc_restore/etc/ /etc/ 2>&1" \
        >> "$LOG_FILE" 2>&1
    
    local rsync_result=$?
    
    # Cleanup
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "sudo rm -rf /tmp/etc_restore /tmp/etc_restore.tar.gz" \
        >> "$LOG_FILE" 2>&1
    
    if [ $rsync_result -eq 0 ]; then
        log_success "/etc directory restored for $vm_name (system files preserved)"
        log_info "Application configurations restored. System remains stable."
        return 0
    else
        log_error "Failed to restore /etc directory for $vm_name"
        log_error "Check log file for details: $LOG_FILE"
        return 1
    fi
}

################################################################################
# Restore Docker data
################################################################################
restore_docker() {
    local vm_name=$1
    local vm_ip=$2
    local timestamp=$3
    
    local backup_path="${BACKUP_ROOT}/app-data/${timestamp}/${vm_name}"
    
    if [ ! -d "$backup_path" ]; then
        log_warning "No Docker backup found for $vm_name at $timestamp"
        return 1
    fi
    
    log_info "Restoring Docker data for $vm_name..."
    
    # Stop running containers
    log_info "Stopping running containers..."
    ssh ${SSH_OPTS} \
        devops@${vm_ip} "docker stop \$(docker ps -q) 2>/dev/null || true" \
        >> "$LOG_FILE" 2>&1
    
    # Restore Docker images
    log_info "Restoring Docker images..."
    for image_file in ${backup_path}/*.tar.gz; do
        if [ -f "$image_file" ] && [[ $(basename "$image_file") != *"volume"* ]]; then
            log_info "Loading image: $(basename $image_file)"
            
            # Copy image to VM
            scp ${SSH_OPTS} \
                "$image_file" \
                devops@${vm_ip}:/tmp/ \
                >> "$LOG_FILE" 2>&1
            
            # Load image
            ssh ${SSH_OPTS} \
                devops@${vm_ip} "docker load < /tmp/$(basename $image_file)" \
                >> "$LOG_FILE" 2>&1
            
            # Cleanup
            ssh ${SSH_OPTS} \
                devops@${vm_ip} "rm -f /tmp/$(basename $image_file)" \
                >> "$LOG_FILE" 2>&1
            
            log_success "Image loaded: $(basename $image_file)"
        fi
    done
    
    # Restore Docker volumes
    log_info "Restoring Docker volumes..."
    for volume_file in ${backup_path}/*_volume.tar.gz; do
        if [ -f "$volume_file" ]; then
            volume_name=$(basename "$volume_file" | sed 's/_volume.tar.gz//')
            log_info "Restoring volume: $volume_name"
            
            # Copy volume backup to VM
            scp ${SSH_OPTS} \
                "$volume_file" \
                devops@${vm_ip}:/tmp/ \
                >> "$LOG_FILE" 2>&1
            
            # Create volume if it doesn't exist
            ssh ${SSH_OPTS} \
                devops@${vm_ip} "docker volume create $volume_name 2>/dev/null || true" \
                >> "$LOG_FILE" 2>&1
            
            # Restore volume data
            ssh ${SSH_OPTS} \
                devops@${vm_ip} "docker run --rm -v ${volume_name}:/volume -v /tmp:/backup alpine tar xzf /backup/$(basename $volume_file) -C /volume" \
                >> "$LOG_FILE" 2>&1
            
            # Cleanup
            ssh ${SSH_OPTS} \
                devops@${vm_ip} "rm -f /tmp/$(basename $volume_file)" \
                >> "$LOG_FILE" 2>&1
            
            log_success "Volume restored: $volume_name"
        fi
    done
    
    # Restore and restart containers from saved configurations
    log_info "Recreating containers from saved configurations..."
    restore_containers "$vm_name" "$vm_ip" "$backup_path"
    
    log_success "Docker data restored for $vm_name"
    return 0
}

################################################################################
# Restore and recreate containers from saved configurations
################################################################################
restore_containers() {
    local vm_name=$1
    local vm_ip=$2
    local backup_path=$3
    
    local containers_list="${backup_path}/containers_list.txt"
    
    if [ ! -f "$containers_list" ]; then
        log_warning "No container list found for $vm_name. Containers must be started manually."
        return 1
    fi
    
    log_info "Found container configurations. Recreating containers..."
    
    # Read each container from the list
    while IFS= read -r container_name; do
        if [ -n "$container_name" ]; then
            local config_file="${backup_path}/${container_name}_config.json"
            
            if [ ! -f "$config_file" ]; then
                log_warning "Configuration not found for container: $container_name"
                continue
            fi
            
            log_info "Recreating container: $container_name"
            
            # Copy config to VM
            scp ${SSH_OPTS} "$config_file" devops@${vm_ip}:/tmp/ >> "$LOG_FILE" 2>&1
            
            # Recreate container using Python script on remote VM
            ssh ${SSH_OPTS} devops@${vm_ip} bash << RECREATE_EOF
# Remove old container if exists
docker rm -f "${container_name}" 2>/dev/null || true

# Use python to parse config and recreate container
python3 << 'PYEOF'
import json
import subprocess
import sys

try:
    with open("/tmp/${container_name}_config.json", 'r') as f:
        config = json.load(f)[0]
    
    name = config['Name'].lstrip('/')
    image = config['Config']['Image']
    ports = config['HostConfig']['PortBindings'] or {}
    env_vars = config['Config']['Env'] or []
    volumes = config['HostConfig']['Binds'] or []
    restart_policy = config['HostConfig']['RestartPolicy']['Name']
    
    # Build docker run command
    cmd = ['docker', 'run', '-d', '--name', name]
    
    # Add restart policy
    if restart_policy and restart_policy != 'no':
        cmd.extend(['--restart', restart_policy])
    
    # Add port mappings
    for container_port, host_bindings in ports.items():
        if host_bindings:
            for binding in host_bindings:
                host_port = binding.get('HostPort', '')
                if host_port:
                    port_num = container_port.split('/')[0]
                    cmd.extend(['-p', f"{host_port}:{port_num}"])
    
    # Add environment variables
    for env in env_vars:
        if '=' in env:
            cmd.extend(['-e', env])
    
    # Add volume mounts
    for volume in volumes:
        cmd.extend(['-v', volume])
    
    # Add image
    cmd.append(image)
    
    # Execute docker run command
    print(f"Starting container: {name}")
    print(f"Command: {' '.join(cmd)}")
    result = subprocess.run(cmd, capture_output=True, text=True)
    
    if result.returncode == 0:
        print(f"✓ Container {name} started successfully")
        print(f"Container ID: {result.stdout.strip()}")
        sys.exit(0)
    else:
        print(f"✗ Failed to start container {name}")
        print(f"Error: {result.stderr}")
        sys.exit(1)
        
except Exception as e:
    print(f"✗ Error recreating container: {e}", file=sys.stderr)
    import traceback
    traceback.print_exc()
    sys.exit(1)
PYEOF

# Cleanup config file
rm -f "/tmp/${container_name}_config.json"
RECREATE_EOF
            
            if [ $? -eq 0 ]; then
                log_success "Container recreated and started: $container_name"
            else
                log_error "Failed to recreate container: $container_name (check if python3 is installed)"
            fi
        fi
    done < "$containers_list"
    
    log_success "All containers processed for $vm_name"
    return 0
}

################################################################################
# Restore VM
################################################################################
restore_vm() {
    local vm_name=$1
    local vm_ip=$2
    local timestamp=$3
    local restore_type=$4
    
    log_info "----------------------------------------"
    log_info "Restoring: $vm_name ($vm_ip)"
    log_info "Type: $restore_type"
    log_info "----------------------------------------"
    
    case $restore_type in
        home)
            restore_home "$vm_name" "$vm_ip" "$timestamp"
            ;;
        etc)
            restore_etc "$vm_name" "$vm_ip" "$timestamp"
            ;;
        docker)
            restore_docker "$vm_name" "$vm_ip" "$timestamp"
            ;;
        all)
            restore_home "$vm_name" "$vm_ip" "$timestamp"
            restore_etc "$vm_name" "$vm_ip" "$timestamp"
            
            # Restore Docker data only for app and web servers
            if [ "$vm_name" == "app" ] || [ "$vm_name" == "web1" ] || [ "$vm_name" == "web2" ]; then
                restore_docker "$vm_name" "$vm_ip" "$timestamp"
            fi
            ;;
        *)
            log_error "Invalid restore type: $restore_type"
            usage
            ;;
    esac
}

################################################################################
# Main function
################################################################################
main() {
    # Parse command line options
    while [[ $# -gt 0 ]]; do
        case $1 in
            -f|--force)
                FORCE_MODE=true
                shift
                ;;
            -*)
                log_error "Unknown option: $1"
                usage
                ;;
            *)
                break
                ;;
        esac
    done
    
    local timestamp=$1
    local vm_target=$2
    local restore_type=$3
    
    # Validate arguments
    if [ $# -ne 3 ]; then
        usage
    fi
    
    # Get latest backup if requested
    if [ "$timestamp" == "latest" ]; then
        timestamp=$(get_latest_backup)
        if [ -z "$timestamp" ]; then
            log_error "No backups found"
            exit 1
        fi
        log_info "Using latest backup: $timestamp"
    fi
    
    # Validate backup exists
    validate_backup "$timestamp"
    
    log_info "========================================"
    log_info "Starting Restore Process"
    log_info "========================================"
    log_info "Timestamp: $timestamp"
    log_info "Target: $vm_target"
    log_info "Type: $restore_type"
    if [ "$FORCE_MODE" = true ]; then
        log_info "Mode: FORCE (no confirmations)"
    fi
    log_info "========================================"
    
    # Restore specific VM or all VMs
    if [ "$vm_target" == "all" ]; then
        for vm_name in "${VM_ORDER[@]}"; do
            vm_ip="${VMS[$vm_name]}"
            restore_vm "$vm_name" "$vm_ip" "$timestamp" "$restore_type"
        done
    else
        if [ -z "${VMS[$vm_target]}" ]; then
            log_error "Invalid VM name: $vm_target"
            usage
        fi
        
        vm_ip="${VMS[$vm_target]}"
        restore_vm "$vm_target" "$vm_ip" "$timestamp" "$restore_type"
    fi
    
    log_success "========================================"
    log_success "Restore Process Completed!"
    log_success "========================================"
    log_info "Log file: $LOG_FILE"
}

################################################################################
# Execute main function
################################################################################
main "$@"

exit 0
