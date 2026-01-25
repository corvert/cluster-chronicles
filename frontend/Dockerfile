# Frontend Dockerfile
# Flask app serving static HTML with server metrics endpoint

FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install Python dependencies
COPY requirements.txt .

# Upgrade pip, setuptools, and wheel to fix vulnerabilities
RUN pip install --no-cache-dir --upgrade pip setuptools "wheel>=0.46.2" && \
    pip list | grep wheel && \
    find /usr/local/lib/python3.11/site-packages -type d -name "wheel-0.45*" -exec rm -rf {} + 2>/dev/null || true

RUN pip install --no-cache-dir -r requirements.txt && \
    pip list | grep wheel

# Copy static files
RUN mkdir -p /usr/share/nginx/html
COPY index.html styles.css /usr/share/nginx/html/

# Copy Flask application
COPY app.py .
COPY version.txt .

# Expose port 8080
EXPOSE 8080

# Run with Gunicorn
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--timeout", "60", "--access-logfile", "-", "--error-logfile", "-", "--log-level", "info", "app:app"]