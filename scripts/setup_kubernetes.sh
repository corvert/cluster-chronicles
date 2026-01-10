#!/bin/bash
set -e

echo "=========================================="
echo "Setting up Kubernetes with Minikube"
echo "=========================================="

# Check if minikube is installed
if ! command -v minikube &> /dev/null; then
    echo "Installing Minikube..."
    curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
    sudo install minikube-linux-amd64 /usr/local/bin/minikube
    rm minikube-linux-amd64
    echo "✓ Minikube installed"
fi

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "Installing kubectl..."
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm kubectl
    echo "✓ kubectl installed"
fi

# Start minikube
echo "Starting Minikube cluster..."
minikube start --cpus=4 --memory=8192 --driver=docker

# Enable ingress addon
echo "Enabling Ingress addon..."
minikube addons enable ingress

# Enable metrics-server
echo "Enabling metrics-server..."
minikube addons enable metrics-server

# Build images in minikube context
echo "Building Docker images in Minikube..."
eval $(minikube docker-env)

echo "Building backend image..."
docker build -t backend:latest ./backend/

echo "Building frontend image..."
docker build -t frontend:latest ./frontend/

# Create monitoring namespace
echo "Creating monitoring namespace..."
kubectl apply -f kubernetes/monitoring/namespace.yaml

# Deploy storage
echo "Deploying persistent volumes..."
kubectl apply -f kubernetes/storage/

# Deploy backend
echo "Deploying backend..."
kubectl apply -f kubernetes/backend/

# Deploy frontend
echo "Deploying frontend..."
kubectl apply -f kubernetes/frontend/

# Deploy ingress
echo "Deploying ingress..."
kubectl apply -f kubernetes/ingress/

# Deploy monitoring
echo "Deploying monitoring stack..."
kubectl apply -f kubernetes/monitoring/namespace.yaml
kubectl apply -f kubernetes/monitoring/prometheus-rbac.yaml
kubectl apply -f kubernetes/monitoring/alerts/prometheus-rules.yaml
kubectl apply -f kubernetes/monitoring/alertmanager.yaml
kubectl apply -f kubernetes/monitoring/grafana-datasources.yaml
kubectl apply -f kubernetes/monitoring/grafana-dashboards-provider.yaml
kubectl apply -f kubernetes/monitoring/grafana-dashboards.yaml
kubectl apply -f kubernetes/monitoring/prometheus.yaml
kubectl apply -f kubernetes/monitoring/grafana.yaml

# Deploy logging (EFK stack)
echo "Deploying EFK logging stack..."
kubectl apply -f kubernetes/logging/namespace.yaml
kubectl apply -f kubernetes/logging/elasticsearch.yaml
kubectl apply -f kubernetes/logging/elasticsearch-exporter.yaml
kubectl apply -f kubernetes/logging/fluent-bit-rbac.yaml
kubectl apply -f kubernetes/logging/fluent-bit-configmap.yaml
kubectl apply -f kubernetes/logging/fluent-bit-daemonset.yaml
kubectl apply -f kubernetes/logging/kibana.yaml

echo "Deploying Kibana dashboards..."
kubectl apply -f kubernetes/logging/kibana-dashboards-configmap.yaml
kubectl apply -f kubernetes/logging/kibana-dashboard-import-job.yaml

echo "Waiting for Elasticsearch to be ready..."
kubectl wait --for=condition=ready pod -l app=elasticsearch -n logging --timeout=300s || echo "Warning: Elasticsearch may not be ready yet"

echo "Deploying log retention policies..."
kubectl apply -f kubernetes/logging/elasticsearch-ilm-policy.yaml
kubectl apply -f kubernetes/logging/elasticsearch-curator-cronjob.yaml

echo ""
echo "=========================================="
echo "Waiting for deployments to be ready..."
echo "=========================================="
kubectl wait --for=condition=ready pod -l app=backend --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=frontend --timeout=120s || true

echo ""
echo "=========================================="
echo "Kubernetes Cluster Status"
echo "=========================================="
kubectl get nodes
echo ""
kubectl get pods --all-namespaces
echo ""
kubectl get services --all-namespaces

echo ""
echo "=========================================="
echo "Access Information:"
echo "=========================================="
echo "Minikube IP: $(minikube ip)"
echo "Frontend:    http://$(minikube ip)"
echo "Grafana:     http://$(minikube ip):30300"
echo "Kibana:      http://$(minikube ip):30601"
echo ""
echo "To access via ingress, add to /etc/hosts:"
echo "$(minikube ip) automation-alchemy.local"
echo ""
echo "Minikube Dashboard: minikube dashboard"
echo "Tunnel Services:    minikube tunnel"
echo "=========================================="
