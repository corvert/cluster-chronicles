# Backend Dockerfile
# Python-based API for infrastructure metrics

FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Copy requirements first for better caching
COPY requirements.txt .

# Upgrade pip, setuptools, and wheel to fix vulnerabilities
RUN pip install --no-cache-dir --upgrade pip setuptools "wheel>=0.46.2"

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app.py .
COPY version.txt .

# Expose backend API port
EXPOSE 5000

# Run the application with Gunicorn with access logs
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "4", "--timeout", "120", "--access-logfile", "-", "--error-logfile", "-", "--log-level", "info", "app:app"]