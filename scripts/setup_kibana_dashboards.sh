#!/bin/bash
set -e

echo "=========================================="
echo "Setting up Kibana Dashboards"
echo "=========================================="

# Wait for Kibana to be ready
echo "Waiting for Kibana to be ready..."
kubectl wait --for=condition=ready pod -l app=kibana -n logging --timeout=300s

echo "Port-forwarding Kibana..."
kubectl port-forward -n logging svc/kibana 5601:5601 &
PF_PID=$!
sleep 5

echo ""
echo "Creating index pattern..."
curl -X POST "http://localhost:5601/api/data_views/data_view" \
  -H "kbn-xsrf: true" \
  -H "Content-Type: application/json" \
  -d '{
    "data_view": {
      "title": "kubernetes-*",
      "name": "Kubernetes Logs",
      "timeFieldName": "@timestamp"
    }
  }' 2>/dev/null || echo "Index pattern may already exist"

echo ""
echo "=========================================="
echo "Kibana Setup Complete!"
echo "=========================================="
echo ""
echo "Access Kibana at: http://localhost:5601"
echo ""
echo "To view logs, follow these steps:"
echo ""
echo "1. CLUSTER LOGS DASHBOARD:"
echo "   - Go to: Discover"
echo "   - Index: kubernetes-*"
echo "   - Add columns: kubernetes.namespace_name, kubernetes.pod_name, log"
echo "   - Filter: (leave empty for all cluster logs)"
echo ""
echo "2. APPLICATION LOGS DASHBOARD:"
echo "   - Go to: Discover"
echo "   - Index: kubernetes-*"
echo "   - Add filter: kubernetes.labels.app is one of (backend OR frontend)"
echo "   - Add columns: kubernetes.labels.app, kubernetes.pod_name, log"
echo ""
echo "3. POD AND CONTAINER LOGS DASHBOARD:"
echo "   - Go to: Discover"
echo "   - Index: kubernetes-*"
echo "   - Add columns: kubernetes.namespace_name, kubernetes.pod_name,"
echo "     kubernetes.container_name, stream, log"
echo "   - Use filters to select specific pods or namespaces"
echo ""
echo "=========================================="
echo ""
echo "Press Ctrl+C to stop port-forwarding when done"
wait $PF_PID
