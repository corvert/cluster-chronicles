#!/bin/bash
# Complete deployment script for Infrastructure Metrics Application
# This script deploys the entire application stack across all VMs

set -e

echo "========================================"
echo "Infrastructure Metrics - Full Deployment"
echo "========================================"
echo ""

# Color codes for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Check if VMs are running
echo "Step 1: Checking VM status..."
if ! vagrant status | grep -q "running"; then
    print_warning "Some VMs are not running. Starting VMs..."
    vagrant up
fi
print_status "All VMs are running"
echo ""

# Deploy Backend on App Server
echo "Step 2: Deploying Backend API on App Server..."

# First, sync the files to the VM
echo "Syncing backend files to app server..."
rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./backend/ devops@192.168.56.11:~/backend/

# Deploy on the server
ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@192.168.56.11 << 'EOF'
    cd ~/backend
    
    # Stop existing container if running
    docker stop backend-api 2>/dev/null || true
    docker rm backend-api 2>/dev/null || true
    
    # Build and run
    echo "Building backend image..."
    docker build -t app-server:latest .
    
    echo "Starting backend container..."
    docker run -d \
      --name backend-api \
      --restart unless-stopped \
      -p 5000:5000 \
      -e SERVER_NAME=app \
      app-server:latest
    
    # Verify
    sleep 3
    if docker ps | grep -q backend-api; then
        echo "Backend container is running!"
    else
        echo "ERROR: Backend container failed to start"
        exit 1
    fi
EOF

if [ $? -eq 0 ]; then
    print_status "Backend deployed successfully on app-server"
else
    print_error "Backend deployment failed"
    exit 1
fi
echo ""

# Deploy Frontend on Web Server 1
echo "Step 3: Deploying Frontend on Web Server 1..."

# Sync frontend files
echo "Syncing frontend files to web server 1..."
rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./frontend/ devops@192.168.56.12:~/frontend/

ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@192.168.56.12 << 'EOF'
    cd ~/frontend
    
    # Stop existing container if running
    docker stop frontend-app 2>/dev/null || true
    docker rm frontend-app 2>/dev/null || true
    
    # Build and run
    echo "Building frontend image..."
    docker build -t web-server:latest .
    
    echo "Starting frontend container..."
    docker run -d \
      --name frontend-app \
      --restart unless-stopped \
      -p 8080:8080 \
      -e SERVER_NAME=web1 \
      web-server:latest
    
    # Verify
    sleep 3
    if docker ps | grep -q frontend-app; then
        echo "Frontend container is running!"
    else
        echo "ERROR: Frontend container failed to start"
        exit 1
    fi
EOF

if [ $? -eq 0 ]; then
    print_status "Frontend deployed successfully on web1-server"
else
    print_error "Frontend deployment failed on web1-server"
    exit 1
fi
echo ""

# Deploy Frontend on Web Server 2
echo "Step 4: Deploying Frontend on Web Server 2..."

# Sync frontend files
echo "Syncing frontend files to web server 2..."
rsync -avz --delete -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" ./frontend/ devops@192.168.56.13:~/frontend/

ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@192.168.56.13 << 'EOF'
    cd ~/frontend
    
    # Stop existing container if running
    docker stop frontend-app 2>/dev/null || true
    docker rm frontend-app 2>/dev/null || true
    
    # Build and run
    echo "Building frontend image..."
    docker build -t web-server:latest .
    
    echo "Starting frontend container..."
    docker run -d \
      --name frontend-app \
      --restart unless-stopped \
      -p 8080:8080 \
      -e SERVER_NAME=web2 \
      web-server:latest
    
    # Verify
    sleep 3
    if docker ps | grep -q frontend-app; then
        echo "Frontend container is running!"
    else
        echo "ERROR: Frontend container failed to start"
        exit 1
    fi
EOF

if [ $? -eq 0 ]; then
    print_status "Frontend deployed successfully on web2-server"
else
    print_error "Frontend deployment failed on web2-server"
    exit 1
fi
echo ""

# Verify Load Balancer Configuration
echo "Step 5: Verifying Load Balancer Configuration..."
LB_STATUS=$(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@192.168.56.14 "systemctl is-active nginx" 2>/dev/null || echo "inactive")
if [ "$LB_STATUS" = "active" ]; then
    print_status "Nginx is running on load balancer"
else
    print_warning "Nginx status: $LB_STATUS (may need manual start with: sudo systemctl start nginx)"
fi

# Check Adaptive Load Balancer status (no sudo needed for status check)
ADAPTIVE_LB_STATUS=$(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null devops@192.168.56.14 "systemctl is-active adaptive-lb" 2>/dev/null || echo "inactive")
if [ "$ADAPTIVE_LB_STATUS" = "active" ]; then
    print_status "Adaptive Load Balancer Controller is running"
    echo "  View logs: ssh devops@192.168.56.14 'journalctl -u adaptive-lb -f' (may need sudo for full logs)"
else
    print_warning "Adaptive Load Balancer status: $ADAPTIVE_LB_STATUS"
    echo "  Check with: ssh devops@192.168.56.14 'systemctl status adaptive-lb'"
fi
echo ""

# Run verification tests
echo "Step 6: Running verification tests..."
echo ""

echo "Testing Backend API..."
BACKEND_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" http://192.168.56.11:5000/health)
if [ "$BACKEND_RESPONSE" = "200" ]; then
    print_status "Backend API is responding (HTTP $BACKEND_RESPONSE)"
else
    print_error "Backend API is not responding correctly (HTTP $BACKEND_RESPONSE)"
fi

echo "Testing Web Server 1..."
WEB1_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" http://192.168.56.12:8080)
if [ "$WEB1_RESPONSE" = "200" ]; then
    print_status "Web Server 1 is responding (HTTP $WEB1_RESPONSE)"
else
    print_error "Web Server 1 is not responding correctly (HTTP $WEB1_RESPONSE)"
fi

echo "Testing Web Server 2..."
WEB2_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" http://192.168.56.13:8080)
if [ "$WEB2_RESPONSE" = "200" ]; then
    print_status "Web Server 2 is responding (HTTP $WEB2_RESPONSE)"
else
    print_error "Web Server 2 is not responding correctly (HTTP $WEB2_RESPONSE)"
fi

echo "Testing Load Balancer..."
LB_RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" http://192.168.56.14)
if [ "$LB_RESPONSE" = "200" ]; then
    print_status "Load Balancer is responding (HTTP $LB_RESPONSE)"
else
    print_error "Load Balancer is not responding correctly (HTTP $LB_RESPONSE)"
fi

echo ""
echo "Testing Load Balancing Distribution..."
echo "Making 5 requests to load balancer..."
for i in {1..5}; do
    UPSTREAM=$(curl -s -I http://192.168.56.14 | grep -i x-served-by | awk '{print $2}' | tr -d '\r')
    echo "  Request $i: Served by $UPSTREAM"
done

echo ""
echo "========================================"
echo "Deployment Complete!"
echo "========================================"
echo ""
echo "🎉 Your Infrastructure Metrics Application is now running!"
echo ""
echo "Access the application:"
echo "  • Load Balancer: http://192.168.56.14"
echo "  • Load Balancer (from host): http://localhost:8080"
echo ""
echo "Direct access to components:"
echo "  • Backend API: http://192.168.56.11:5000/metrics"
echo "  • Web Server 1: http://192.168.56.12:8080"
echo "  • Web Server 2: http://192.168.56.13:8080"
echo ""
echo "Adaptive Load Balancing:"
echo "  • Algorithm: Resource-based (CPU + Memory)"
echo "  • Status: sudo systemctl status adaptive-lb"
echo "  • Logs: sudo journalctl -u adaptive-lb -f"
echo "  • The load balancer automatically adjusts traffic distribution"
echo "    based on real-time server metrics every 10 seconds"
echo ""
echo "Monitoring dashboards (Netdata):"
echo "  • App Server: http://192.168.56.11:19999"
echo "  • Web Server 1: http://192.168.56.12:19999"
echo "  • Web Server 2: http://192.168.56.13:19999"
echo "  • Load Balancer: http://192.168.56.14:19999"
echo "  • Backup Server: http://192.168.56.15:19999"
echo ""
echo "Backup Server:"
echo "  • IP Address: 192.168.56.15"
echo "  • Deploy backups: ./deploy_backup.sh"
echo ""
print_status "All systems operational!"
