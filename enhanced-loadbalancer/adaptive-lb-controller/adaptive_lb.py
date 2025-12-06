#!/usr/bin/env python3
"""
Adaptive Load Balancer Controller
Dynamically adjusts Nginx upstream weights based on real-time server metrics

This service:
1. Continuously monitors web server health and resource usage
2. Calculates optimal weights based on available resources
3. Updates Nginx configuration dynamically
4. Provides monitoring endpoint for observability
"""

import time
import logging
import requests
import subprocess
import json
from typing import Dict, List, Tuple
from dataclasses import dataclass
from datetime import datetime

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger('adaptive-lb')

@dataclass
class ServerMetrics:
    """Container for server health metrics"""
    hostname: str
    ip: str
    cpu_percent: float
    memory_percent: float
    is_healthy: bool
    response_time_ms: float
    last_updated: datetime

class AdaptiveLoadBalancer:
    """
    Adaptive Load Balancer Controller
    
    Implements resource-based load balancing by:
    - Monitoring CPU and memory usage of backend servers
    - Calculating weights inversely proportional to resource usage
    - Dynamically updating Nginx upstream configuration
    """
    
    def __init__(self, servers: List[Dict], update_interval: int = 10):
        """
        Initialize the adaptive load balancer
        
        Args:
            servers: List of server configurations with 'ip' and 'port'
            update_interval: Seconds between metric updates (default: 10)
        """
        self.servers = servers
        self.update_interval = update_interval
        self.metrics_cache: Dict[str, ServerMetrics] = {}
        self.nginx_config_path = '/etc/nginx/sites-available/load-balancer'
        self.nginx_upstream_zone = 'frontend_servers'
        
        logger.info(f"Initialized Adaptive LB with {len(servers)} servers")
        logger.info(f"Update interval: {update_interval} seconds")
    
    def fetch_server_metrics(self, server: Dict) -> ServerMetrics:
        """
        Fetch health and resource metrics from a web server
        
        Args:
            server: Server configuration dict
            
        Returns:
            ServerMetrics object with current server state
        """
        ip = server['ip']
        port = server['port']
        url = f"http://{ip}:{port}/server-metrics"
        
        try:
            start_time = time.time()
            response = requests.get(url, timeout=5)
            response_time = (time.time() - start_time) * 1000  # Convert to ms
            
            if response.status_code == 200:
                data = response.json()
                
                return ServerMetrics(
                    hostname=data.get('hostname', 'unknown'),
                    ip=ip,
                    cpu_percent=data.get('cpu_percent', 0),
                    memory_percent=data.get('memory_percent', 0),
                    is_healthy=True,
                    response_time_ms=round(response_time, 2),
                    last_updated=datetime.now()
                )
            else:
                logger.warning(f"Server {ip} returned status {response.status_code}")
                return self._create_unhealthy_metrics(ip, response_time)
                
        except requests.RequestException as e:
            logger.error(f"Failed to fetch metrics from {ip}: {e}")
            return self._create_unhealthy_metrics(ip, 0)
    
    def _create_unhealthy_metrics(self, ip: str, response_time: float) -> ServerMetrics:
        """Create metrics object for unhealthy server"""
        return ServerMetrics(
            hostname='unknown',
            ip=ip,
            cpu_percent=100.0,  # Treat as fully loaded
            memory_percent=100.0,
            is_healthy=False,
            response_time_ms=response_time,
            last_updated=datetime.now()
        )
    
    def calculate_weight(self, metrics: ServerMetrics) -> int:
        """
        Calculate optimal weight based on server metrics
        
        Algorithm:
        - Weight is inversely proportional to resource usage
        - Lower CPU/Memory = Higher weight = More traffic
        - Unhealthy servers get weight of 0
        - Weights range from 0 to 100
        
        Formula: weight = 100 - ((cpu_percent + memory_percent) / 2)
        
        Args:
            metrics: ServerMetrics object
            
        Returns:
            Weight value (0-100)
        """
        if not metrics.is_healthy:
            return 0
        
        # Calculate average resource usage
        avg_usage = (metrics.cpu_percent + metrics.memory_percent) / 2
        
        # Invert: low usage = high weight
        # Add minimum weight of 1 for healthy servers
        weight = max(1, int(100 - avg_usage))
        
        logger.debug(
            f"Server {metrics.ip}: "
            f"CPU={metrics.cpu_percent}%, "
            f"Memory={metrics.memory_percent}%, "
            f"Weight={weight}"
        )
        
        return weight
    
    def update_nginx_config(self, weights: Dict[str, int]) -> bool:
        """
        Update Nginx upstream configuration with new weights
        
        Args:
            weights: Dictionary mapping server IPs to weights
            
        Returns:
            True if update successful, False otherwise
        """
        try:
            # Build new upstream configuration
            upstream_servers = []
            for server in self.servers:
                ip = server['ip']
                port = server['port']
                weight = weights.get(ip, 1)
                
                if weight > 0:
                    upstream_servers.append(f"    server {ip}:{port} weight={weight};")
                else:
                    # Mark as down instead of removing
                    upstream_servers.append(f"    server {ip}:{port} weight=1 down;")
            
            # Read current config
            with open(self.nginx_config_path, 'r') as f:
                config = f.read()
            
            # Replace upstream block
            upstream_block = f"""upstream {self.nginx_upstream_zone} {{
{chr(10).join(upstream_servers)}
}}"""
            
            # Simple replacement of upstream block
            import re
            pattern = r'upstream\s+' + re.escape(self.nginx_upstream_zone) + r'\s*{[^}]*}'
            new_config = re.sub(pattern, upstream_block, config, flags=re.DOTALL)
            
            # Write new config
            with open(self.nginx_config_path, 'w') as f:
                f.write(new_config)
            
            # Test configuration
            result = subprocess.run(
                ['nginx', '-t'],
                capture_output=True,
                text=True
            )
            
            if result.returncode != 0:
                logger.error(f"Nginx config test failed: {result.stderr}")
                return False
            
            # Reload Nginx
            result = subprocess.run(
                ['systemctl', 'reload', 'nginx'],
                capture_output=True,
                text=True
            )
            
            if result.returncode != 0:
                logger.error(f"Nginx reload failed: {result.stderr}")
                return False
            
            logger.info(f"✓ Nginx configuration updated successfully")
            return True
            
        except Exception as e:
            logger.error(f"Failed to update Nginx config: {e}")
            return False
    
    def collect_metrics(self) -> Dict[str, ServerMetrics]:
        """
        Collect metrics from all servers
        
        Returns:
            Dictionary mapping server IPs to their metrics
        """
        metrics = {}
        
        for server in self.servers:
            ip = server['ip']
            server_metrics = self.fetch_server_metrics(server)
            metrics[ip] = server_metrics
            
            # Log server status
            if server_metrics.is_healthy:
                logger.info(
                    f"✓ {server_metrics.hostname} ({ip}): "
                    f"CPU={server_metrics.cpu_percent}%, "
                    f"Memory={server_metrics.memory_percent}%, "
                    f"Response={server_metrics.response_time_ms}ms"
                )
            else:
                logger.warning(f"✗ {ip}: Server unhealthy or unreachable")
        
        return metrics
    
    def run(self):
        """
        Main control loop
        
        Continuously:
        1. Collect metrics from all servers
        2. Calculate optimal weights
        3. Update Nginx configuration
        4. Sleep until next interval
        """
        logger.info("=" * 60)
        logger.info("Adaptive Load Balancer Controller Started")
        logger.info("=" * 60)
        logger.info(f"Monitoring {len(self.servers)} servers")
        logger.info(f"Update interval: {self.update_interval}s")
        logger.info("Press Ctrl+C to stop")
        logger.info("=" * 60)
        
        iteration = 0
        
        try:
            while True:
                iteration += 1
                logger.info(f"\n--- Update Cycle {iteration} ---")
                
                # Collect metrics
                self.metrics_cache = self.collect_metrics()
                
                # Calculate weights
                weights = {}
                for ip, metrics in self.metrics_cache.items():
                    weights[ip] = self.calculate_weight(metrics)
                
                # Log weight distribution
                total_weight = sum(w for w in weights.values() if w > 0)
                logger.info("\nWeight Distribution:")
                for ip, weight in weights.items():
                    if weight > 0:
                        percentage = (weight / total_weight * 100) if total_weight > 0 else 0
                        logger.info(f"  {ip}: weight={weight} ({percentage:.1f}% of traffic)")
                    else:
                        logger.info(f"  {ip}: DOWN (0% of traffic)")
                
                # Update Nginx
                if self.update_nginx_config(weights):
                    logger.info("✓ Load balancer updated successfully")
                else:
                    logger.error("✗ Failed to update load balancer")
                
                # Sleep until next interval
                logger.info(f"\nSleeping for {self.update_interval} seconds...\n")
                time.sleep(self.update_interval)
                
        except KeyboardInterrupt:
            logger.info("\n\nShutting down gracefully...")
            logger.info("Adaptive Load Balancer Controller stopped")
        except Exception as e:
            logger.error(f"Fatal error: {e}", exc_info=True)
            raise

def main():
    """Main entry point"""
    
    # Configuration
    SERVERS = [
        {'ip': '192.168.56.12', 'port': 8080},  # web1
        {'ip': '192.168.56.13', 'port': 8080},  # web2
    ]
    
    UPDATE_INTERVAL = 10  # seconds
    
    # Create and run controller
    controller = AdaptiveLoadBalancer(
        servers=SERVERS,
        update_interval=UPDATE_INTERVAL
    )
    
    controller.run()

if __name__ == '__main__':
    main()
