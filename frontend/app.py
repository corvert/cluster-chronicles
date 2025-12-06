#!/usr/bin/env python3
"""
Frontend Server Application
Serves static frontend and provides server metrics for adaptive load balancing
"""

from flask import Flask, send_from_directory, jsonify
from flask_cors import CORS
import psutil
import socket
import os

app = Flask(__name__)
CORS(app)

# Path to static files
STATIC_DIR = '/usr/share/nginx/html'


@app.route('/')
def index():
    """Serve the main HTML page"""
    return send_from_directory(STATIC_DIR, 'index.html')


@app.route('/<path:path>')
def static_files(path):
    """Serve static files (CSS, JS, etc.)"""
    return send_from_directory(STATIC_DIR, path)


@app.route('/server-metrics', methods=['GET'])
def server_metrics():
    """
    Provide server metrics for adaptive load balancing
    Returns current CPU and memory usage
    """
    try:
        cpu_percent = psutil.cpu_percent(interval=0.5)
        memory = psutil.virtual_memory()

        return jsonify({
            "hostname": os.environ.get('SERVER_NAME', socket.gethostname()),
            "cpu_percent": round(cpu_percent, 2),
            "memory_percent": round(memory.percent, 2),
            "status": "healthy"
        }), 200
    except Exception as e:
        return jsonify({
            "status": "error",
            "message": str(e)
        }), 500


@app.route('/metrics', methods=['GET'])
def full_metrics():
    """
    Provide comprehensive server metrics for monitoring dashboard
    Returns detailed CPU, memory, disk, and system information
    """
    try:
        import platform
        from datetime import datetime

        # CPU information
        cpu_count = psutil.cpu_count(logical=True)
        cpu_percent = psutil.cpu_percent(interval=1, percpu=False)
        cpu_freq = psutil.cpu_freq()

        # Memory information
        memory = psutil.virtual_memory()
        memory_total_gb = round(memory.total / (1024 ** 3), 2)
        memory_used_gb = round(memory.used / (1024 ** 3), 2)
        memory_available_gb = round(memory.available / (1024 ** 3), 2)

        # Disk information
        disk = psutil.disk_usage('/')
        disk_total_gb = round(disk.total / (1024 ** 3), 2)
        disk_used_gb = round(disk.used / (1024 ** 3), 2)
        disk_free_gb = round(disk.free / (1024 ** 3), 2)

        # System information
        hostname = os.environ.get('SERVER_NAME', socket.gethostname())
        os_type = platform.system()
        os_release = platform.release()
        architecture = platform.machine()

        # Uptime
        boot_time = psutil.boot_time()
        uptime_seconds = datetime.now().timestamp() - boot_time
        uptime_hours = round(uptime_seconds / 3600, 2)

        return jsonify({
            "status": "success",
            "server": {
                "hostname": hostname,
                "server_type": "frontend",
                "os": {
                    "type": os_type,
                    "release": os_release,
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
                "available_gb": memory_available_gb,
                "usage_percent": round(memory.percent, 2)
            },
            "disk": {
                "total_gb": disk_total_gb,
                "used_gb": disk_used_gb,
                "free_gb": disk_free_gb,
                "usage_percent": round(disk.percent, 2)
            },
            "system": {
                "uptime_hours": uptime_hours,
                "python_version": platform.python_version()
            }
        }), 200
    except Exception as e:
        return jsonify({
            "status": "error",
            "message": str(e)
        }), 500


@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({
        "status": "healthy",
        "service": "frontend-server",
        "hostname": socket.gethostname()
    }), 200


@app.route('/version', methods=['GET'])
def version():
    """Version endpoint for CI/CD tracking"""
    version_info = {"version": "unknown", "service": "frontend-server"}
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


if __name__ == '__main__':
    # Run on all interfaces
    app.run(host='0.0.0.0', port=8080, debug=False)
