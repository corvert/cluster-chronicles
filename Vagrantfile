# -*- mode: ruby -*-
# vi: set ft=ruby :

# Force libvirt as the default provider for better Linux performance
# Why did this: KVM/libvirt provides native Linux virtualization without VMX conflicts
VAGRANT_DEFAULT_PROVIDER = "libvirt"

# Read the DEVOPS_SUDO_PASS from environment
DEVOPS_PASSWORD = ENV['DEVOPS_SUDO_PASS'] || 'changeme'  # Default password - CHANGE THIS!

Vagrant.configure("2") do |config|
  # Hostmanager configuration for automatic DNS resolution
  # Why did this: Eliminates need for manual /etc/hosts entries, enables hostname-based communication
  #config.hostmanager.enabled = true          # Auto-manage hostname resolution
  #config.hostmanager.manage_host = true      # Update host machine's /etc/hosts
  #config.hostmanager.include_offline = true  # Keep entries even when VMs are down
  #config.hostmanager.ignore_private_ip = false # Use private IPs for hostname resolution
  
  # Base configuration - using libvirt compatible box
  # Why did this: generic/ubuntu2204 provides better libvirt compatibility than ubuntu/jammy64
  BOX_IMAGE = "generic/ubuntu2204"  # Ubuntu 22.04 LTS for libvirt
  
  # Read SSH public key from standard location
  # Why did this: Enables passwordless authentication and follows security best practices
  ssh_key_path = File.expand_path("~/.ssh/id_ed25519.pub")
  SSH_PUBLIC_KEY = File.exist?(ssh_key_path) ? File.read(ssh_key_path).strip : ""

  # VM definitions with role-based resource allocation
  # Why did this: Different roles require different resources; load balancer needs less CPU/RAM than app server
  VMS = [
    # App server: Higher resources for application processing
    { name: "app", hostname: "app-server", private_ip: "192.168.56.11", vpn_ip: "10.0.0.1", cpu: 2, ram: 3072 },
    
    # Web servers: Moderate resources for serving static content and handling requests
    { name: "web1", hostname: "web1-server", private_ip: "192.168.56.12", vpn_ip: "10.0.0.2", cpu: 1, ram: 2048 },
    { name: "web2", hostname: "web2-server", private_ip: "192.168.56.13", vpn_ip: "10.0.0.3", cpu: 1, ram: 2048 },
    
    # Load balancer: Minimal resources with port forwarding for external access
    # Why did this: Port forwarding provides external access without bridge network complexity
     { name: "lb", hostname: "load-balancer", private_ip: "192.168.56.14", vpn_ip: "10.0.0.4", cpu: 1, ram: 3072 },
    
    # Backup server: Dedicated VM for automated backups with sufficient storage
    # Why did this: Separate backup server ensures data redundancy and disaster recovery capability
    { name: "backup", hostname: "backup-server", private_ip: "192.168.56.15", vpn_ip: "10.0.0.5", cpu: 1, ram: 1536 },
    
    # CI/CD server: Dedicated VM for Jenkins CI/CD pipeline
    # Why did this: Separate CI/CD server isolates build/test environment from production
    { name: "cicd", hostname: "cicd-server", private_ip: "192.168.56.16", vpn_ip: "10.0.0.6", cpu: 2, ram: 3072 },
    
    # Monitoring & Logging server: Prometheus, Grafana, ELK stack
    # Why did this: Centralized monitoring and logging for entire infrastructure
    { name: "monitoring", hostname: "monitoring-logging", private_ip: "192.168.56.17", vpn_ip: "10.0.0.7", cpu: 4, ram: 8192 },
  ]

  VMS.each do |vm|
    config.vm.define vm[:name] do |node|
      node.vm.box = BOX_IMAGE
      node.vm.hostname = vm[:hostname]
      
      # Private network for inter-VM communication
      # Why did this: Isolates VM traffic from host network while enabling internal communication
      node.vm.network "private_network", ip: vm[:private_ip]
      
      # Port forwarding for load balancer external access
      # Why did this: WiFi interfaces cannot be bridged, use port forwarding instead
      # Access load balancer at http://localhost:8080 from your host machine
      if vm[:name] == "lb"
        node.vm.network "forwarded_port", guest: 80, host: 8080, host_ip: "0.0.0.0"
      end
      
      # Port forwarding for CI/CD server external access
      # Access Jenkins at http://localhost:9090 from your host machine
      if vm[:name] == "cicd"
        node.vm.network "forwarded_port", guest: 8080, host: 9090, host_ip: "0.0.0.0"
      end
      
      # Port forwarding for monitoring server external access
      if vm[:name] == "monitoring"
        node.vm.network "forwarded_port", guest: 9090, host: 9091, host_ip: "0.0.0.0"  # Prometheus
        node.vm.network "forwarded_port", guest: 3000, host: 3000, host_ip: "0.0.0.0"  # Grafana
        node.vm.network "forwarded_port", guest: 5601, host: 5601, host_ip: "0.0.0.0"  # Kibana
      end
      
      
      # KVM/libvirt-specific configuration
      node.vm.provider "libvirt" do |libvirt|
        libvirt.driver = "kvm"                    # Use KVM hypervisor
        libvirt.memory = vm[:ram]                 # Role-appropriate memory allocation
        libvirt.cpus = vm[:cpu]                   # Role-appropriate CPU allocation
        libvirt.nested = true                     # Enable nested virtualization
        libvirt.cpu_mode = "host-model"           # Better performance with host CPU features
        libvirt.disk_driver :cache => "writeback" # Improved disk I/O performance
        libvirt.graphics_type = "none"            # Headless mode for better performance
        libvirt.machine_type = "q35"              # Modern machine type
        
        # Use default libvirt network to avoid conflicts
      end
      
      # Shared folder for WireGuard configuration files
      # Why did this: Enables centralized VPN config management from host
      node.vm.synced_folder "./wireguard", "/home/vagrant/wireguard", type: "rsync", rsync__exclude: [".git/"]
      
      # Shared folder for application deployment
      # Why did this: Enables easy deployment of containerized applications
      node.vm.synced_folder ".", "/vagrant", type: "rsync", rsync__exclude: [".git/", ".vagrant/"]

      # Main provisioning script with comprehensive security hardening
      node.vm.provision "shell", inline: <<-SHELL
        # Set system hostname
        # Why did this: Ensures consistent identification across network
        sudo hostnamectl set-hostname #{vm[:name]}
        
        # Configure /etc/hosts for hostname resolution between VMs
        # Dynamically generated from VMS array to maintain consistency

        # Why did this: Enables hostname-based communication without DNS or hostmanager plugin
        cat <<HOSTS_EOF | sudo tee -a /etc/hosts
#{VMS.map { |v| "#{v[:private_ip]}  #{v[:hostname]}" }.join("\n")}
HOSTS_EOF
        
        
        # Non-interactive package management to prevent hangs
        # Why did this: Automation requires unattended installations
        export DEBIAN_FRONTEND=noninteractive
        
        # System updates for security patches
        # Why did this: Start with latest security updates before configuration
        sudo apt-get update -y && sudo apt-get dist-upgrade -y

        # Create dedicated DevOps user with sudo privileges
        # Why did this: Separation of concerns - dedicated user for operational tasks
        id devops 2>/dev/null || sudo adduser --disabled-password --gecos "" devops
        echo "devops:#{DEVOPS_PASSWORD}" | sudo chpasswd
        sudo usermod -aG sudo devops

        # SSH key-based authentication setup
        # Why did this: More secure than passwords, enables automation
        sudo mkdir -p /home/devops/.ssh
        
        # Add SSH public key if available
        if [ -n "#{SSH_PUBLIC_KEY}" ]; then
          echo '#{SSH_PUBLIC_KEY}' | sudo tee /home/devops/.ssh/authorized_keys
        else
          echo "Warning: No SSH public key found. Please generate one with: ssh-keygen -t ed25519"
          # Create empty authorized_keys for manual key addition
          sudo touch /home/devops/.ssh/authorized_keys
        fi
        
        sudo chown -R devops:devops /home/devops/.ssh
        sudo chmod 700 /home/devops/.ssh    # Directory: owner read/write/execute only
        sudo chmod 600 /home/devops/.ssh/authorized_keys  # File: owner read/write only

        # SSH hardening configuration
        # Why did this: Reduces attack surface and enforces secure authentication
        
        # Remove cloud-init SSH config that overrides our settings
        # Why did this: cloud-init re-enables password auth, conflicting with security policy
        
        
        sudo sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
        sudo sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
        sudo sed -i 's/^#*Protocol.*/Protocol 2/' /etc/ssh/sshd_config
        grep -q '^Protocol 2' /etc/ssh/sshd_config || echo 'Protocol 2' | sudo tee -a /etc/ssh/sshd_config
        echo "AllowUsers devops vagrant" | sudo tee -a /etc/ssh/sshd_config
        sudo systemctl restart ssh
        sudo rm -f /etc/ssh/sshd_config.d/50-cloud-init.conf
        sudo systemctl restart ssh
        # Secure default file permissions
        # Why did this: umask 027 makes files readable by owner/group, not world-readable
        echo "umask 027" | sudo tee -a /etc/profile

        # Firewall configuration with default-deny policy
        # Why did this: Security by default - deny all, allow only necessary services
        sudo apt-get install -y ufw
        sudo ufw default deny incoming   # Block all incoming by default
        sudo ufw default allow outgoing  # Allow outgoing for updates/communication
        sudo ufw allow 19999/tcp         # Netdata monitoring port
        sudo ufw allow ssh               # SSH for management
        sudo ufw --force enable          # Enable without interactive prompt

        # Automatic security updates
        # Why did this: Ensures systems stay patched without manual intervention
        sudo apt-get install -y unattended-upgrades
        sudo dpkg-reconfigure --priority=low unattended-upgrades

        # Intrusion Prevention System (IPS) with Fail2Ban
        # Why did this: Automatically blocks malicious IP addresses after failed attempts
        sudo apt-get install -y fail2ban
        sudo systemctl enable --now fail2ban
        sudo systemctl start fail2ban

        # WireGuard VPN configuration
        # Why did this: Provides encrypted communication channel between VMs
        sudo apt-get install -y wireguard
        sudo cp /home/vagrant/wireguard/#{vm[:name]}_wg0.conf /etc/wireguard/wg0.conf
        sudo chmod 600 /etc/wireguard/wg0.conf  # Restrict access to VPN config
        sudo systemctl enable wg-quick@wg0      # Auto-start VPN on boot
        sudo systemctl start wg-quick@wg0       # Start VPN immediately

        # Install Docker for containerization
        # Why did this: Modern application deployment requires containerization
        curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
        sudo sh /tmp/get-docker.sh
        
        # Add devops user to docker group for non-root access
        # Why did this: Enables devops user to manage containers without sudo (after re-login)
        sudo usermod -aG docker devops
        sudo usermod -aG docker vagrant
        
        # Start and enable Docker service
        sudo systemctl enable docker
        sudo systemctl start docker

        # System monitoring with Netdata
        # Why did this: Real-time performance monitoring for troubleshooting and optimization
        wget -O /tmp/netdata-kickstart.sh https://get.netdata.cloud/kickstart.sh && sh /tmp/netdata-kickstart.sh
        
        sudo apt install traceroute  
        echo "Provisioning for #{vm[:name]} complete!"
      SHELL

      
      
      # Configure passwordless sudo for backup operations (only on target VMs)
      if ["app", "web1", "web2", "lb"].include?("#{vm[:name]}")
        node.vm.provision "shell", inline: <<-SHELL
          echo "Configuring passwordless sudo for backup commands on #{vm[:name]}..."
          
          # Create sudoers file for backup commands
          cat > /tmp/devops-backup << 'EOF'
# Allow devops user to run specific backup-related commands without password
# This is required for automated backups from the backup server

# Backup /etc directory
devops ALL=(ALL) NOPASSWD: /bin/tar czf /tmp/etc_backup_*.tar.gz /etc

# Cleanup temporary files
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/etc_backup_*.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/*.tar.gz
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/containers_list.txt
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/images_list.txt
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/volumes_list.txt
devops ALL=(ALL) NOPASSWD: /bin/rm -f /tmp/*_volume.tar.gz
EOF
      
          # Install the sudoers file
          sudo cp /tmp/devops-backup /etc/sudoers.d/devops-backup
          sudo chmod 0440 /etc/sudoers.d/devops-backup
          sudo chown root:root /etc/sudoers.d/devops-backup
          rm /tmp/devops-backup
          
          echo "✓ Backup sudo permissions configured for #{vm[:name]}"
        SHELL
      end
      
      # Application server specific configuration
      # Why did this: Backend API needs to accept requests from web servers
      if vm[:name] == "app"
        node.vm.provision "shell", inline: <<-SHELL
          # Allow backend API traffic from web servers
          # Why did this: Web servers need to fetch metrics from backend API
          sudo ufw allow from 192.168.56.12 to any port 5000 proto tcp comment 'Backend API for web1'
          sudo ufw allow from 192.168.56.13 to any port 5000 proto tcp comment 'Backend API for web2'
          sudo ufw reload
          
          echo "App server firewall configured for backend API"
        SHELL
      end
      
      # Web servers specific configuration
      # Why did this: Frontend containers need to be accessible by load balancer
      if vm[:name] == "web1" || vm[:name] == "web2"
        node.vm.provision "shell", inline: <<-SHELL
          # Allow frontend traffic from load balancer
          # Why did this: Load balancer needs to forward requests to web servers
          sudo ufw allow from 192.168.56.14 to any port 8080 proto tcp comment 'Frontend from LB'
          sudo ufw reload
          
          echo "Web server firewall configured for frontend containers"
        SHELL
      end
      
      # Load balancer specific configuration
      # Why did this: Only the load balancer should accept HTTP traffic from external sources
      if vm[:name] == "lb"
        node.vm.provision "shell", inline: <<-SHELL
          # Allow HTTP traffic only on load balancer
          # Why did this: Implements network segmentation - only one entry point for web traffic
          sudo ufw allow 80/tcp
          
          # Install and configure Nginx
          # Why did this: Lightweight, high-performance web server suitable for load balancing
          sudo apt install -y nginx python3-pip
          sudo systemctl enable --now nginx
          
          # Copy load balancer configuration
          # Why did this: Configure Nginx to distribute traffic between web servers
          sudo cp /vagrant/nginx_lb.conf /etc/nginx/sites-available/load-balancer
          sudo ln -sf /etc/nginx/sites-available/load-balancer /etc/nginx/sites-enabled/
          sudo rm -f /etc/nginx/sites-enabled/default
          
          # Test and reload Nginx configuration
          sudo nginx -t && sudo systemctl reload nginx
          
          echo "Load balancer configured with weighted algorithm"
          
          # Install Python dependencies for adaptive load balancer
          # Why did this: Adaptive LB requires Python libraries to monitor and adjust weights
          sudo pip3 install requests psutil
          
          # Copy adaptive load balancer controller
          # Why did this: Enables resource-based load balancing
          sudo mkdir -p /opt/adaptive-lb
          sudo cp /vagrant/enhanced-loadbalancer/adaptive-lb-controller/adaptive_lb.py /opt/adaptive-lb/
          sudo chown -R root:root /opt/adaptive-lb
          sudo chmod 755 /opt/adaptive-lb/adaptive_lb.py
          
          # Create systemd service for adaptive load balancer
          # Why did this: Run as system service for automatic startup and management
          cat <<'SERVICE' | sudo tee /etc/systemd/system/adaptive-lb.service
[Unit]
Description=Adaptive Load Balancer Controller
After=network.target nginx.service
Requires=nginx.service

[Service]
Type=simple
User=root
WorkingDirectory=/opt/adaptive-lb
ExecStart=/usr/bin/python3 /opt/adaptive-lb/adaptive_lb.py
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SERVICE
          
          # Enable and start adaptive load balancer service
          sudo systemctl daemon-reload
          sudo systemctl enable adaptive-lb.service
          sudo systemctl start adaptive-lb.service
          
          echo "✓ Adaptive Load Balancer Controller deployed and started"
          echo "  - Service: adaptive-lb.service"
          echo "  - Logs: journalctl -u adaptive-lb -f"
          echo "  - Status: systemctl status adaptive-lb"

        SHELL
      end
      
      # Backup server specific configuration
      # Why did this: Centralized backup solution for disaster recovery and data protection
      if vm[:name] == "backup"
        node.vm.provision "shell", inline: <<-SHELL
          # Create backup directories
          # Why did this: Organized storage structure for different backup types
          sudo mkdir -p /backup/{app-data,homes,etc-configs,logs}
          sudo chown -R devops:devops /backup
          sudo chmod 750 /backup
          
          # Configure passwordless sudo for devops user on backup server ONLY
          # Why did this: Automated backup scripts need sudo without interactive password prompts
          # Note: Other VMs keep password-protected sudo per project.md security requirements
          echo "devops ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/devops-backup
          sudo chmod 0440 /etc/sudoers.d/devops-backup
          
          # Install backup utilities
          # Why did this: rsync for efficient incremental backups, tar for compression
          sudo apt-get install -y rsync tar gzip
          
          # Copy backup and restore scripts
          # Why did this: Automated backup/restore functionality
          sudo mkdir -p /opt/backup-scripts
          sudo cp /vagrant/backup/scripts/*.sh /opt/backup-scripts/ 2>/dev/null || echo "Backup scripts will be added later"
          sudo chown -R devops:devops /opt/backup-scripts
          sudo chmod 750 /opt/backup-scripts
          sudo chmod 750 /opt/backup-scripts/*.sh 2>/dev/null || true
          
          # Create backup log directory
          # Why did this: Track backup operations for auditing and troubleshooting
          sudo mkdir -p /var/log/backups
          sudo chown devops:devops /var/log/backups
          sudo chmod 750 /var/log/backups
          
          # Allow SSH from all VMs for backup operations
          # Why did this: Backup server needs to pull data from all other VMs
          sudo ufw allow from 192.168.56.11 to any port 22 comment 'SSH from app-server'
          sudo ufw allow from 192.168.56.12 to any port 22 comment 'SSH from web1-server'
          sudo ufw allow from 192.168.56.13 to any port 22 comment 'SSH from web2-server'
          sudo ufw allow from 192.168.56.14 to any port 22 comment 'SSH from lb-server'
          sudo ufw reload
          
          echo "Backup server configured successfully!"
        SHELL
      end
      
      # CI/CD server specific configuration
      # Why did this: Dedicated CI/CD server for Jenkins-based automated deployment pipeline
      if vm[:name] == "cicd"
        node.vm.provision "shell", inline: <<-SHELL
          echo "Configuring CI/CD server with Jenkins..."
          
          # Install Java (required for Jenkins)
          # Why did this: Jenkins requires Java Runtime Environment (Java 17+)
          sudo apt-get install -y openjdk-17-jdk
          
          # Add Jenkins repository and install
          # Why did this: Install stable LTS version of Jenkins
          curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key | sudo tee \
            /usr/share/keyrings/jenkins-keyring.asc > /dev/null
          echo deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] \
            https://pkg.jenkins.io/debian-stable binary/ | sudo tee \
            /etc/apt/sources.list.d/jenkins.list > /dev/null
          
          sudo apt-get update -y
          sudo apt-get install -y jenkins
          
          # Start and enable Jenkins
          # Why did this: Ensure Jenkins starts on boot and runs now
          sudo systemctl enable jenkins
          sudo systemctl start jenkins
          
          # Configure passwordless sudo for Jenkins management commands
          # Why did this: Allow devops user to manage Jenkins via automation scripts
          echo "Configuring passwordless sudo for Jenkins management..."
          cat > /tmp/devops-jenkins << 'SUDOERS'
# Jenkins management commands for devops user
devops ALL=(ALL) NOPASSWD: /bin/systemctl status jenkins
devops ALL=(ALL) NOPASSWD: /bin/systemctl restart jenkins
devops ALL=(ALL) NOPASSWD: /bin/systemctl start jenkins
devops ALL=(ALL) NOPASSWD: /bin/systemctl stop jenkins
devops ALL=(ALL) NOPASSWD: /bin/cat /var/lib/jenkins/secrets/initialAdminPassword
devops ALL=(ALL) NOPASSWD: /bin/cat /var/lib/jenkins/.ssh/id_ed25519.pub
devops ALL=(ALL) NOPASSWD: /bin/cat /var/lib/jenkins/.ssh/id_ed25519
devops ALL=(ALL) NOPASSWD: /bin/mkdir -p /var/lib/jenkins/.ssh
devops ALL=(ALL) NOPASSWD: /bin/mkdir -p /var/lib/jenkins/jobs
devops ALL=(ALL) NOPASSWD: /bin/cp -r /tmp/cicd-config/ /var/lib/jenkins/jobs/
devops ALL=(ALL) NOPASSWD: /bin/chown -R jenkins\\:jenkins /var/lib/jenkins/jobs
devops ALL=(ALL) NOPASSWD: /bin/chown -R jenkins\\:jenkins /var/lib/jenkins/.ssh
devops ALL=(ALL) NOPASSWD: /bin/chmod 700 /var/lib/jenkins/.ssh
devops ALL=(ALL) NOPASSWD: /bin/chmod 600 /var/lib/jenkins/.ssh/id_ed25519
devops ALL=(ALL) NOPASSWD: /bin/chmod 644 /var/lib/jenkins/.ssh/id_ed25519.pub
devops ALL=(ALL) NOPASSWD: /usr/bin/test -f /var/lib/jenkins/.ssh/id_ed25519
devops ALL=(ALL) NOPASSWD: /usr/bin/test -f /var/lib/jenkins/.ssh/id_ed25519.pub
devops ALL=(jenkins) NOPASSWD: /usr/bin/ssh-keygen -t ed25519 -f /var/lib/jenkins/.ssh/id_ed25519 -N *
devops ALL=(jenkins) NOPASSWD: /usr/bin/ssh *
devops ALL=(ALL) NOPASSWD: /bin/chmod 644 /tmp/*.tar
SUDOERS
          
          sudo cp /tmp/devops-jenkins /etc/sudoers.d/devops-jenkins
          sudo chmod 0440 /etc/sudoers.d/devops-jenkins
          sudo chown root:root /etc/sudoers.d/devops-jenkins
          rm /tmp/devops-jenkins
          
          # Verify sudoers syntax
          if sudo visudo -c; then
            echo "✓ Jenkins sudo permissions configured successfully"
          else
            echo "✗ ERROR: Sudoers syntax validation failed"
            sudo rm -f /etc/sudoers.d/devops-jenkins
            exit 1
          fi
          
          # Add jenkins user to docker group
          # Why did this: Jenkins needs to build and manage Docker containers
          sudo usermod -aG docker jenkins
          
          # Restart Jenkins to apply docker group membership
          # Why did this: Group membership changes require process restart to take effect
          sudo systemctl restart jenkins
          echo "Waiting for Jenkins to restart..."
          sleep 10
          
          # Install additional tools
          # Why did this: CI/CD pipeline requires Git for source control, curl/wget for downloads
          sudo apt-get install -y git curl wget python3-pip
          
          # Install Python linting and security tools for Jenkins
          # Why did this: CI/CD pipeline runs code quality checks (flake8, pylint, bandit)
          sudo -H pip3 install flake8 pylint bandit safety
          
          # Make Python tools available to Jenkins user
          sudo -u jenkins pip3 install --user flake8 pylint bandit safety
          
          # Allow Jenkins web interface access
          # Why did this: Access Jenkins UI from external network
          sudo ufw allow 8080/tcp comment 'Jenkins web interface'
          
          # Allow SSH access to all servers for deployment
          # Why did this: Jenkins needs to deploy to all application servers
          sudo ufw allow out to 192.168.56.11 port 22 comment 'SSH to app-server'
          sudo ufw allow out to 192.168.56.12 port 22 comment 'SSH to web1-server'
          sudo ufw allow out to 192.168.56.13 port 22 comment 'SSH to web2-server'
          sudo ufw allow out to 192.168.56.14 port 22 comment 'SSH to lb-server'
          sudo ufw reload
          
          # Wait for Jenkins to start and get initial password
          echo "Waiting for Jenkins to initialize..."
          sleep 30
          
          if [ -f /var/lib/jenkins/secrets/initialAdminPassword ]; then
            echo "=========================================="
            echo "Jenkins Initial Admin Password:"
            sudo cat /var/lib/jenkins/secrets/initialAdminPassword
            echo "=========================================="
          fi
          
          echo "✓ CI/CD server configured successfully"
          echo "  Access Jenkins at: http://192.168.56.16:8080"
          echo "  Or from host: http://localhost:9090"
        SHELL
      end
      
      # Monitoring & Logging server specific configuration
      if vm[:name] == "monitoring"
        node.vm.provision "shell", inline: <<-SHELL
          echo "Configuring monitoring and logging server..."
          
          # Install Docker Compose
          sudo curl -L "https://github.com/docker/compose/releases/download/v2.24.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
          sudo chmod +x /usr/local/bin/docker-compose
          
          # Create directories
          sudo mkdir -p /opt/monitoring/{prometheus,alertmanager,grafana,elasticsearch,logstash,kibana,filebeat}
          sudo chown -R devops:devops /opt/monitoring
          
          # Allow monitoring ports
          sudo ufw allow 9090/tcp comment 'Prometheus'
          sudo ufw allow 3000/tcp comment 'Grafana'
          sudo ufw allow 9093/tcp comment 'Alertmanager'
          sudo ufw allow 9200/tcp comment 'Elasticsearch'
          sudo ufw allow 5601/tcp comment 'Kibana'
          sudo ufw allow 5044/tcp comment 'Logstash Beats'
          sudo ufw reload
          
          echo "✓ Monitoring server configured!"
        SHELL
      end
    end
  end
end