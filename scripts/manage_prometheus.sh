#!/bin/bash
# Prometheus Management Script
# Handles the docker-compose prometheus with proper cleanup

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MONITORING_DIR="$SCRIPT_DIR/../monitoring"
PROM_PORT=9091

cd "$MONITORING_DIR"

case "${1:-}" in
    start)
        echo "Starting Prometheus..."
        
        # Check for stuck containers
        STUCK=$(docker ps -a --filter "name=prometheus" --filter "status=created" --filter "status=removing" --format "{{.Names}}" || true)
        if [ -n "$STUCK" ]; then
            echo "⚠️  Found stuck containers. These require a system reboot to clear:"
            echo "$STUCK"
            echo ""
            echo "Creating new container with different name..."
            CONTAINER_NAME="prometheus_$(date +%s)"
        else
            CONTAINER_NAME="prometheus"
        fi
        
        # Start with docker-compose
        docker-compose up -d prometheus || {
            echo "❌ docker-compose failed. Starting manually..."
            docker run -d --name "$CONTAINER_NAME" --network host \
                --restart unless-stopped \
                -v "$PWD/prometheus/prometheus.yml:/etc/prometheus/prometheus.yml:ro" \
                -v "$PWD/prometheus/alerts:/etc/prometheus/alerts:ro" \
                -v "$PWD/prometheus/k8s-token.txt:/etc/prometheus/k8s-token.txt:ro" \
                prom/prometheus:latest \
                --config.file=/etc/prometheus/prometheus.yml \
                --storage.tsdb.path=/prometheus \
                --storage.tsdb.retention.time=30d \
                --web.console.libraries=/usr/share/prometheus/console_libraries \
                --web.console.templates=/usr/share/prometheus/consoles \
                --web.enable-lifecycle \
                --web.listen-address=0.0.0.0:$PROM_PORT
        }
        
        echo "✅ Prometheus starting..."
        sleep 3
        
        if curl -s http://localhost:$PROM_PORT/-/healthy > /dev/null 2>&1; then
            echo "✅ Prometheus is healthy at http://localhost:$PROM_PORT"
        else
            echo "⚠️  Prometheus may still be starting. Check logs with: docker logs prometheus"
        fi
        ;;
        
    stop)
        echo "Stopping Prometheus..."
        docker-compose down prometheus || docker stop prometheus || echo "⚠️  Container may be stuck (reboot required)"
        ;;
        
    restart)
        $0 stop
        sleep 2
        $0 start
        ;;
        
    status)
        echo "=== Prometheus Status ==="
        echo "Port: $PROM_PORT"
        echo ""
        
        if docker ps --filter name=prometheus --format "{{.Names}}: {{.Status}}" | grep prometheus; then
            echo ""
            if curl -s http://localhost:$PROM_PORT/-/healthy > /dev/null 2>&1; then
                echo "Health: ✅ Healthy"
                echo "URL: http://localhost:$PROM_PORT"
                
                # Check Kubernetes API
                K8S_UP=$(curl -s "http://localhost:$PROM_PORT/api/v1/query?query=up%7Bjob%3D%22kubernetes-apiserver%22%7D" | \
                    python3 -c "import sys,json; r=json.load(sys.stdin)['data']['result']; print(r[0]['value'][1] if r else '0')" 2>/dev/null || echo "0")
                
                if [ "$K8S_UP" = "1" ]; then
                    echo "Kubernetes API: ✅ UP"
                else
                    echo "Kubernetes API: ❌ DOWN (check token)"
                fi
            else
                echo "Health: ❌ Not responding"
            fi
        else
            echo "Status: ❌ Not running"
        fi
        ;;
        
    update-token)
        echo "Updating Kubernetes API token..."
        kubectl create token prometheus -n monitoring --duration=87600h > prometheus/k8s-token.txt
        echo "✅ Token updated"
        echo "Reloading Prometheus config..."
        curl -X POST http://localhost:$PROM_PORT/-/reload
        echo "✅ Config reloaded"
        ;;
        
    logs)
        docker logs -f prometheus
        ;;
        
    *)
        echo "Usage: $0 {start|stop|restart|status|update-token|logs}"
        echo ""
        echo "Commands:"
        echo "  start        - Start Prometheus"
        echo "  stop         - Stop Prometheus"
        echo "  restart      - Restart Prometheus"
        echo "  status       - Show Prometheus status"
        echo "  update-token - Update Kubernetes API token"
        echo "  logs         - Show Prometheus logs"
        exit 1
        ;;
esac
