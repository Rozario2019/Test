#!/bin/bash
#
# PPTP Server Installation Script for Ubuntu 20.04
# This script sets up PPTP server accessible through OpenVPN tunnel
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# PPTP Configuration
PPTP_LOCAL_IP="10.99.99.1"
PPTP_REMOTE_START="10.99.99.10"
PPTP_REMOTE_END="10.99.99.254"
PPTP_SUBNET="10.99.99.0/24"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}"
   exit 1
fi

echo -e "${GREEN}=== PPTP Server Installation ===${NC}"
echo ""

# Install PPTP server
echo -e "${GREEN}[1/5] Installing PPTP server...${NC}"
apt-get update -y
apt-get install -y pptpd

# Configure PPTP server
echo -e "${GREEN}[2/5] Configuring PPTP server...${NC}"

# Backup original config
cp /etc/pptpd.conf /etc/pptpd.conf.backup

# Create PPTP server configuration
cat > /etc/pptpd.conf << EOF
# PPTP Server Configuration
option /etc/ppp/pptpd-options
logwtmp

# Local IP address of PPTP server
localip $PPTP_LOCAL_IP

# Range of IP addresses for PPTP clients
remoteip $PPTP_REMOTE_START-254

# Listen on the OpenVPN interface (tun0)
# PPTP will be accessible only through VPN tunnel
listen 10.8.0.1
EOF

# Configure PPP options for PPTP
echo -e "${GREEN}[3/5] Configuring PPP options...${NC}"
cat > /etc/ppp/pptpd-options << EOF
# PPP options for PPTP

# Server name
name pptpd

# Authentication
refuse-pap
refuse-chap
refuse-mschap
require-mschap-v2
require-mppe-128

# Network settings
ms-dns 8.8.8.8
ms-dns 8.8.4.4

# Logging
debug
dump

# MTU/MRU settings
mtu 1400
mru 1400

# Misc options
lock
nobsdcomp
novj
novjccomp
nologfd
proxyarp
EOF

# Create default PPTP users
echo -e "${GREEN}[4/5] Creating PPTP users...${NC}"
cat > /etc/ppp/chap-secrets << EOF
# PPTP User Credentials
# Format: username  pptpd  password  IP-address
# Use * for any IP address

# Default user (change this!)
vpnuser  pptpd  VerySecurePassword123!  *

# Add more users below:
# user2  pptpd  password2  *
EOF

chmod 600 /etc/ppp/chap-secrets

# Configure additional firewall rules for PPTP
echo -e "${GREEN}[5/5] Configuring firewall rules...${NC}"

# Get default interface
DEFAULT_IFACE=$(ip route | grep default | awk '{print $5}' | head -1)

# NAT for PPTP network
iptables -t nat -A POSTROUTING -s $PPTP_SUBNET -o $DEFAULT_IFACE -j MASQUERADE
iptables -t nat -A POSTROUTING -s $PPTP_SUBNET -o tun0 -j MASQUERADE

# Forward traffic from PPTP network
iptables -A FORWARD -i ppp+ -o $DEFAULT_IFACE -j ACCEPT
iptables -A FORWARD -i $DEFAULT_IFACE -o ppp+ -m state --state RELATED,ESTABLISHED -j ACCEPT
iptables -A FORWARD -i ppp+ -o tun0 -j ACCEPT
iptables -A FORWARD -i tun0 -o ppp+ -m state --state RELATED,ESTABLISHED -j ACCEPT

# Save iptables rules
netfilter-persistent save

# Enable and start PPTP server
systemctl enable pptpd
systemctl restart pptpd

echo ""
echo -e "${GREEN}=== PPTP Server Installation Complete ===${NC}"
echo ""
echo "PPTP Server IP (inside VPN): 10.8.0.1"
echo "PPTP Clients will get IP: $PPTP_REMOTE_START - $PPTP_REMOTE_END"
echo ""
echo -e "${YELLOW}Default PPTP credentials:${NC}"
echo "Username: vpnuser"
echo "Password: VerySecurePassword123!"
echo ""
echo -e "${RED}IMPORTANT: Change the default password in /etc/ppp/chap-secrets${NC}"
echo ""
echo "To add more PPTP users, edit /etc/ppp/chap-secrets"
echo "Format: username  pptpd  password  *"
echo ""
