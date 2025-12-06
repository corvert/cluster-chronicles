#!/bin/bash
################################################################################
# Setup Weekly Backup Cron Job
#
# Purpose: Configures automated weekly backups to run every Sunday at 2:00 AM
#
# Author: DevOps Team
# Created: 2025-10-25
################################################################################

set -e

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================"
echo -e "Setting Up Weekly Backup Schedule"
echo -e "========================================${NC}"
echo ""

# Ensure scripts are executable
echo -e "${YELLOW}→${NC} Making backup scripts executable..."
chmod +x /opt/backup-scripts/backup_full.sh
chmod +x /opt/backup-scripts/restore_full.sh
echo -e "${GREEN}✓${NC} Scripts are now executable"
echo ""

# Create cron job for weekly backups
echo -e "${YELLOW}→${NC} Configuring weekly backup schedule..."

# Remove any existing backup cron jobs
crontab -l 2>/dev/null | grep -v "backup_full.sh" | crontab - 2>/dev/null || true

# Add new cron job (every Sunday at 2:00 AM)
(crontab -l 2>/dev/null; echo "# Weekly full backup - runs every Sunday at 2:00 AM") | crontab -
(crontab -l 2>/dev/null; echo "0 2 * * 0 /opt/backup-scripts/backup_full.sh >> /var/log/backups/cron_backup.log 2>&1") | crontab -

echo -e "${GREEN}✓${NC} Cron job configured successfully"
echo ""

# Display current crontab
echo -e "${BLUE}Current backup schedule:${NC}"
crontab -l | grep -A1 "Weekly full backup" || echo "No backup schedule found"
echo ""

# Create test backup script
echo -e "${YELLOW}→${NC} Creating test backup script..."
cat > /opt/backup-scripts/test_backup.sh <<'EOF'
#!/bin/bash
# Test backup script - runs a quick backup to verify setup

echo "======================================"
echo "Running Test Backup"
echo "======================================"
echo ""

# Run backup script
/opt/backup-scripts/backup_full.sh

echo ""
echo "======================================"
echo "Test Backup Complete!"
echo "======================================"
echo ""
echo "Check backup directory: /backup/"
echo "Check log file: /var/log/backups/"
EOF

chmod +x /opt/backup-scripts/test_backup.sh
echo -e "${GREEN}✓${NC} Test backup script created: /opt/backup-scripts/test_backup.sh"
echo ""

# Display usage information
echo -e "${BLUE}========================================"
echo -e "Backup System Configuration Complete!"
echo -e "========================================${NC}"
echo ""
echo -e "${GREEN}Automated Backups:${NC}"
echo "  Schedule: Every Sunday at 2:00 AM"
echo "  Retention: 28 days (4 weeks)"
echo "  Location: /backup/"
echo ""
echo -e "${GREEN}Manual Backup Commands:${NC}"
echo "  Full backup:  /opt/backup-scripts/backup_full.sh"
echo "  Test backup:  /opt/backup-scripts/test_backup.sh"
echo ""
echo -e "${GREEN}Restore Commands:${NC}"
echo "  List backups: /opt/backup-scripts/restore_full.sh"
echo "  Restore all:  /opt/backup-scripts/restore_full.sh latest all all"
echo "  Restore VM:   /opt/backup-scripts/restore_full.sh latest [vm] all"
echo ""
echo -e "${GREEN}Log Files:${NC}"
echo "  Backup logs: /var/log/backups/"
echo "  Cron log:    /var/log/backups/cron_backup.log"
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo "  1. Run test backup: sudo /opt/backup-scripts/test_backup.sh"
echo "  2. Verify SSH access to all VMs from backup server"
echo "  3. Monitor first scheduled backup on Sunday at 2:00 AM"
echo ""

exit 0
