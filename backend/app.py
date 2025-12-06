#!/usr/bin/env python3
"""
Backend API for Infrastructure Metrics
Provides a /metrics endpoint with system information
"""

from flask import Flask, jsonify, Response
from flask_cors import CORS
from prometheus_client import Counter, Histogram, Gauge, generate_latest, REGISTRY
import platform
import socket
import psutil
import os
import requests
import time
from concurrent.futures import ThreadPoolExecutor, as_completed

app = Flask(__name__)
CORS(app)  # Enable CORS for frontend access

# Prometheus metrics
REQUEST_COUNT = Counter('backend_requests_total', 'Total backend API requests', ['method', 'endpoint', 'status'])
REQUEST_DURATION = Histogram('backend_request_duration_seconds', 'Backend API request duration', ['method', 'endpoint'])
CPU_USAGE = Gauge('backend_cpu_usage_percent', 'Backend server CPU usage percentage')
MEMORY_USAGE = Gauge('backend_memory_usage_percent', 'Backend server memory usage percentage')
DISK_USAGE = Gauge('backend_disk_usage_percent', 'Backend server disk usage percentage')
ACTIVE_REQUESTS = Gauge('backend_active_requests', 'Number of active requests')
ERROR_COUNT = Counter('backend_errors_total', 'Total backend API errors', ['endpoint'])

# Define server endpoints for aggregation
SERVERS = {
    'web1': 'http://192.168.56.12:8080/metrics',
    'web2': 'http://192.168.56.13:8080/metrics',
    'app': None  # Will use local metrics
}


def get_local_metrics():
    """Get metrics from the current (app) server"""
    try:
        # Update Prometheus gauges
        cpu_percent = psutil.cpu_percent(interval=1, percpu=False)
        memory = psutil.virtual_memory()
        disk = psutil.disk_usage('/')
        
        CPU_USAGE.set(cpu_percent)
        MEMORY_USAGE.set(memory.percent)
        DISK_USAGE.set(disk.percent)
        
        # Get CPU information
        cpu_count = psutil.cpu_count(logical=True)
        cpu_freq = psutil.cpu_freq()

        # Get memory information
        memory_total_gb = round(memory.total / (1024 ** 3), 2)
        memory_used_gb = round(memory.used / (1024 ** 3), 2)
        memory_percent = memory.percent

        # Get disk information
        disk_total_gb = round(disk.total / (1024 ** 3), 2)
        disk_used_gb = round(disk.used / (1024 ** 3), 2)
        disk_percent = disk.percent

        # System information
        hostname = os.environ.get('SERVER_NAME', socket.gethostname())
        os_type = platform.system()
        os_release = platform.release()
        os_version = platform.version()
        architecture = platform.machine()

        # Get uptime
        boot_time = psutil.boot_time()
        from datetime import datetime
        uptime_seconds = datetime.now().timestamp() - boot_time
        uptime_hours = round(uptime_seconds / 3600, 2)

        return {
            "status": "success",
            "server": {
                "hostname": hostname,
                "server_type": "backend",
                "responding_server": "app-server (Backend API)",
                "os": {
                    "type": os_type,
                    "release": os_release,
                    "version": os_version,
                    "architecture": architecture,
                    "platform": platform.platform()
                }
            },
            "cpu": {
                "count": cpu_count,
                "usage_percent": round(cpu_percent, 2),
                "frequency_mhz": round(cpu_freq.current, 2) if cpu_freq else "N/A"
            },
            "memory": {
                "total_gb": memory_total_gb,
                "used_gb": memory_used_gb,
                "available_gb": round(memory.available / (1024 ** 3), 2),
                "usage_percent": round(memory_percent, 2)
            },
            "disk": {
                "total_gb": disk_total_gb,
                "used_gb": disk_used_gb,
                "free_gb": round(disk.free / (1024 ** 3), 2),
                "usage_percent": round(disk_percent, 2)
            },
            "system": {
                "uptime_hours": uptime_hours,
                "python_version": platform.python_version()
            }
        }
    except Exception as e:
        ERROR_COUNT.labels(endpoint='get_local_metrics').inc()
        return {
            "status": "error",
            "server": {"hostname": os.environ.get('SERVER_NAME', socket.gethostname())},
            "message": str(e)
        }


@app.before_request
def before_request():
    """Track active requests"""
    ACTIVE_REQUESTS.inc()


@app.after_request
def after_request(response):
    """Track request metrics"""
    ACTIVE_REQUESTS.dec()
    return response


@app.route('/prometheus', methods=['GET'])
@app.route('/prometheus/metrics', methods=['GET'])
def prometheus_metrics():
    """
    Prometheus metrics endpoint
    Returns metrics in Prometheus exposition format
    """
    REQUEST_COUNT.labels(method='GET', endpoint='/prometheus', status=200).inc()
    return Response(generate_latest(REGISTRY), mimetype='text/plain')


def fetch_server_metrics(server_name, url):
    """Fetch metrics from a remote server"""
    try:
        response = requests.get(url, timeout=3)
        if response.ok:
            data = response.json()
            data['server_name'] = server_name
            return data
        else:
            return {
                "status": "error",
                "server_name": server_name,
                "message": f"HTTP {response.status_code}"
            }
    except requests.exceptions.RequestException as e:
        return {
            "status": "error",
            "server_name": server_name,
            "message": str(e)
        }


@app.route('/metrics', methods=['GET'])
def metrics():
    """
    Return comprehensive infrastructure metrics for the backend server
    """
    REQUEST_COUNT.labels(method='GET', endpoint='/metrics', status=200).inc()
    start_time = time.time()
    result = jsonify(get_local_metrics()), 200
    REQUEST_DURATION.labels(method='GET', endpoint='/metrics').observe(time.time() - start_time)
    return result


@app.route('/metrics/all', methods=['GET'])
def metrics_all():
    """
    Return aggregated metrics from all servers in the infrastructure
    Fetches metrics from web1, web2, and app server
    """
    REQUEST_COUNT.labels(method='GET', endpoint='/metrics/all', status=200).inc()
    start_time = time.time()
    
    all_metrics = {}

    # Get app server metrics (local)
    all_metrics['app'] = get_local_metrics()

    # Fetch metrics from web servers in parallel
    with ThreadPoolExecutor(max_workers=3) as executor:
        futures = {}
        for server_name, url in SERVERS.items():
            if url:  # Skip app server (already have local metrics)
                future = executor.submit(fetch_server_metrics, server_name, url)
                futures[future] = server_name

        # Collect results
        for future in as_completed(futures):
            server_name = futures[future]
            try:
                all_metrics[server_name] = future.result()
            except Exception as e:
                ERROR_COUNT.labels(endpoint='/metrics/all').inc()
                all_metrics[server_name] = {
                    "status": "error",
                    "server_name": server_name,
                    "message": str(e)
                }
    
    REQUEST_DURATION.labels(method='GET', endpoint='/metrics/all').observe(time.time() - start_time)
    return jsonify({
        "status": "success",
        "timestamp": time.time(),
        "servers": all_metrics
    }), 200


@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({"status": "healthy", "service": "backend-api"}), 200


@app.route('/server-metrics', methods=['GET'])
def server_metrics():
    """
    Lightweight endpoint for load balancer health checks
    Returns current CPU and memory usage for adaptive load balancing
    """
    try:
        cpu_percent = psutil.cpu_percent(interval=0.5)
        memory = psutil.virtual_memory()

        return jsonify({
            "hostname": socket.gethostname(),
            "cpu_percent": round(cpu_percent, 2),
            "memory_percent": round(memory.percent, 2),
            "status": "healthy"
        }), 200
    except Exception as e:
        return jsonify({
            "status": "error",
            "message": str(e)
        }), 500


@app.route('/version', methods=['GET'])
def version():
    """Version endpoint for CI/CD tracking"""
    version_info = {"version": "unknown", "service": "backend-api"}
    try:
        # Try to read version from file
        version_file = os.path.join(os.path.dirname(__file__), 'version.txt')
        if os.path.exists(version_file):
            with open(version_file, 'r') as f:
                content = f.read().strip()
                # Parse VERSION='x.x.x' format
                if 'VERSION=' in content:
                    version_info["version"] = content.split("'")[1]
                else:
                    version_info["version"] = content
    except Exception as e:
        version_info["error"] = str(e)

    return jsonify(version_info), 200


@app.route('/', methods=['GET'])
def root():
    """Root endpoint"""
    return jsonify({
        "message": "Infrastructure Metrics Backend API",
        "endpoints": {
            "/metrics": "Get comprehensive infrastructure metrics",
            "/metrics/all": "Get aggregated metrics from all servers",
            "/health": "Health check",
            "/server-metrics": "Server metrics for load balancing",
            "/version": "Get application version"
        }
    }), 200


# if __name__ == '__main__':
#     # Run on all interfaces to allow container access
#     app.run(host='0.0.0.0', port=5000, debug=False)
