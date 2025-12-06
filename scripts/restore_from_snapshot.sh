#!/bin/bash
# Quick safety backup script

echo "Restoring VM snapshots..."

# 1. Take VM snapshots (fast, captures entire system state)
echo "Restoring VM snapshots..."
for vm in app web1 web2 lb backup cicd; do
    vagrant snapshot restore $vm "$vm-after-vagrant-up"
done

echo "✓ Restore complete!"
echo ""

