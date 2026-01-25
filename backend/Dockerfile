# Backend Dockerfile
# Python-based API for infrastructure metrics

FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Copy requirements first for better caching
COPY requirements.txt .

# Upgrade pip, setuptools, and wheel to fix vulnerabilities
RUN pip install --no-cache-dir --upgrade pip setuptools "wheel>=0.46.2" && \
    pip list | grep wheel && \
    find /usr/local/lib/python3.11/site-packages -type d -name "wheel-0.45*" -exec rm -rf {} + 2>/dev/null || true

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt && \
    pip list | grep wheel

# Copy application code
COPY app.py .
COPY version.txt .

# Expose backend API port
EXPOSE 5000

# Run the application with Gunicorn with access logs
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "4", "--timeout", "120", "--access-logfile", "-", "--error-logfile", "-", "--log-level", "info", "app:app"]