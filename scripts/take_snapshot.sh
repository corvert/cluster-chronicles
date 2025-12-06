#!/bin/bash
# Quick safety backup script

echo "Creating safety backup before changes..."

# 1. Take VM snapshots (fast, captures entire system state)
echo "Taking VM snapshots..."
for vm in app web1 web2 lb backup cicd; do
    vagrant snapshot save $vm "$vm-after-deploy-all" --force
done

echo "vagrant snapshot list"
vagrant snapshot list

echo "✓ Safety backup complete!"
echo ""
echo "To restore:"
echo "  From snapshot: vagrant snapshot restore <vm> <snapshot-name>"
