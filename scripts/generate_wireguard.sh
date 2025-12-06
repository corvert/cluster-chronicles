#!/bin/bash

# Script to generate WireGuard VPN configuration for multi-VM environment
# This creates a mesh network where all VMs can communicate securely with each other

# Create wireguard directory to organize all VPN-related files
mkdir -p wireguard
cd wireguard

# Define VM names and their corresponding VPN IP addresses
# Why did this: Using a private subnet (10.0.0.0/24) that doesn't conflict with
# the existing private network (192.168.56.0/24) used by Vagrant/VirtualBox
declare -A ips=(
  ["app"]="10.0.0.1"    # Application server gets .1 for easy identification
  ["web1"]="10.0.0.2"   # Web servers get sequential IPs for consistency
  ["web2"]="10.0.0.3"   
  ["lb"]="10.0.0.4"     # Load balancer gets .4 to match its role as the gateway
  ["backup"]="10.0.0.5"  # Backup server gets .5 for potential future use
  ["cicd"]="10.0.0.6"   # CI/CD server for Jenkins pipeline
)

# Define the order of VM processing
# Why did this: Load balancer first as it's the entry point, then app server (most critical),
# followed by web servers in order
names=(lb app web1 web2 backup cicd)

# Define endpoints (actual network addresses where WireGuard listens)
# Why did this: Using the private network IPs (192.168.56.x) with standard WireGuard port 51820
# This allows VMs to reach each other's WireGuard interfaces over the existing private network
declare -A endpoints=(
  ["app"]="192.168.56.11:51820"   # Matches the private_ip from Vagrantfile
  ["web1"]="192.168.56.12:51820"  
  ["web2"]="192.168.56.13:51820"  
  ["lb"]="192.168.56.14:51820"   
  ["backup"]="192.168.56.15:51820"
  ["cicd"]="192.168.56.16:51820"
)

# Generate private/public key pairs for each VM
# Why did this: Each VM needs its own cryptographic identity for secure communication
echo "Generating cryptographic keys for each VM..."
for name in "${names[@]}"; do
  echo "Processing keys for $name..."
  # Generate private key and derive public key from it
  # Why did this: WireGuard uses Curve25519 for key exchange, providing modern cryptography
  wg genkey | tee ${name}_privatekey | wg pubkey > ${name}_publickey
  if [[ $? -ne 0 ]]; then
    echo "Error: Failed to generate keys for $name"
    exit 1
  fi
done

echo "Generating WireGuard configuration files..."
# Generate configuration file for each VM
# Why did this: Each VM needs a complete config with its own settings and all peer information
for name in "${names[@]}"; do
  echo "Creating config for $name..."
  priv=$(cat ${name}_privatekey)
  ip=${ips[$name]}
  
  # Start building the configuration file
  # [Interface] section defines this VM's WireGuard settings
  conf="[Interface]
PrivateKey = $priv
Address = $ip/24
ListenPort = 51820
"
  # Why did this for Interface settings:
  # - PrivateKey: This VM's secret key for decryption
  # - Address: VPN IP with /24 subnet (supports 254 hosts, plenty for this setup)
  # - ListenPort: Standard WireGuard port 51820 (can be changed if needed)

  # Add peer configurations for all other VMs
  # Why did this: Full mesh network allows any VM to communicate directly with any other VM
  # This provides redundancy and optimal routing without a central hub
  for peer in "${names[@]}"; do
    if [[ "$peer" != "$name" ]]; then  # Don't add self as peer
      pub=$(cat ${peer}_publickey)
      peer_ip=${ips[$peer]}
      peer_endpoint=${endpoints[$peer]}
      
      # Add peer configuration block
      conf+="
[Peer]
PublicKey = $pub
AllowedIPs = $peer_ip/32
Endpoint = $peer_endpoint
PersistentKeepalive = 25
"
      # Why did this for Peer settings:
      # - PublicKey: Peer's public key for encryption/authentication
      # - AllowedIPs: /32 means only this specific IP is routed through this peer
      # - Endpoint: Where to reach this peer's WireGuard interface
      # - PersistentKeepalive: Sends keepalive every 25 seconds to maintain NAT mappings
      #   and detect when peers go offline (important for VMs that may suspend/resume)
    fi
  done
  
  # Write the complete configuration to file
  # Why did this: Filename matches Vagrant provisioning expectation (${vm_name}_wg0.conf)
  echo "$conf" > ${name}_wg0.conf
  if [[ $? -ne 0 ]]; then
    echo "Error: Failed to write config for $name"
    exit 1
  fi
done

echo "WireGuard keys and configs generated in wireguard/ directory."