#!/bin/bash
#
# OpenVPN Server Installation Script for Ubuntu 20.04
# This script sets up OpenVPN server with support for PPTP inside VPN tunnel
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration variables
OPENVPN_DIR="/etc/openvpn"
EASY_RSA_DIR="/etc/openvpn/easy-rsa"
SERVER_NAME="server"
VPN_SUBNET="10.8.0.0"
VPN_NETMASK="255.255.255.0"
VPN_PORT="1194"
VPN_PROTO="udp"
DNS1="8.8.8.8"
DNS2="8.8.4.4"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}"
   exit 1
fi

echo -e "${GREEN}=== OpenVPN Server Installation ===${NC}"
echo ""

# Get server public IP
SERVER_IP=$(curl -s ifconfig.me || curl -s icanhazip.com || curl -s ipecho.net/plain)
if [ -z "$SERVER_IP" ]; then
    read -p "Could not detect public IP. Please enter server IP: " SERVER_IP
fi
echo -e "${YELLOW}Server IP: $SERVER_IP${NC}"

# Update system
echo -e "${GREEN}[1/7] Updating system packages...${NC}"
apt-get update -y
apt-get upgrade -y

# Install required packages
echo -e "${GREEN}[2/7] Installing OpenVPN and dependencies...${NC}"
apt-get install -y openvpn easy-rsa iptables-persistent net-tools

# Setup Easy-RSA
echo -e "${GREEN}[3/7] Setting up Easy-RSA...${NC}"
make-cadir "$EASY_RSA_DIR"
cd "$EASY_RSA_DIR"

# Create vars file
cat > vars << EOF
set_var EASYRSA_REQ_COUNTRY    "RU"
set_var EASYRSA_REQ_PROVINCE   "Moscow"
set_var EASYRSA_REQ_CITY       "Moscow"
set_var EASYRSA_REQ_ORG        "VPN-Server"
set_var EASYRSA_REQ_EMAIL      "admin@vpn.local"
set_var EASYRSA_REQ_OU         "VPN"
set_var EASYRSA_KEY_SIZE       2048
set_var EASYRSA_ALGO           rsa
set_var EASYRSA_CA_EXPIRE      3650
set_var EASYRSA_CERT_EXPIRE    3650
EOF

# Initialize PKI
echo -e "${GREEN}[4/7] Generating certificates...${NC}"
./easyrsa init-pki
echo -e "yes\n" | ./easyrsa build-ca nopass
./easyrsa gen-req server nopass
echo -e "yes\n" | ./easyrsa sign-req server server
./easyrsa gen-dh
openvpn --genkey --secret "$OPENVPN_DIR/ta.key"

# Copy certificates to OpenVPN directory
cp pki/ca.crt "$OPENVPN_DIR/"
cp pki/issued/server.crt "$OPENVPN_DIR/"
cp pki/private/server.key "$OPENVPN_DIR/"
cp pki/dh.pem "$OPENVPN_DIR/"

# Create server configuration
echo -e "${GREEN}[5/7] Creating OpenVPN server configuration...${NC}"
cat > "$OPENVPN_DIR/server.conf" << EOF
# OpenVPN Server Configuration
port $VPN_PORT
proto $VPN_PROTO
dev tun

# Certificates
ca ca.crt
cert server.crt
key server.key
dh dh.pem
tls-auth ta.key 0

# Network configuration
server $VPN_SUBNET $VPN_NETMASK
ifconfig-pool-persist ipp.txt

# Push routes to clients
push "redirect-gateway def1 bypass-dhcp"
push "dhcp-option DNS $DNS1"
push "dhcp-option DNS $DNS2"

# Allow clients to see each other
client-to-client

# Keep alive settings
keepalive 10 120

# Security settings
cipher AES-256-CBC
auth SHA256
user nobody
group nogroup

# Persistence
persist-key
persist-tun

# Logging
status /var/log/openvpn/openvpn-status.log
log-append /var/log/openvpn/openvpn.log
verb 3

# Allow multiple clients with same certificate (optional)
duplicate-cn

# Push route for PPTP network (will be configured)
push "route 10.99.99.0 255.255.255.0"
EOF

# Create log directory
mkdir -p /var/log/openvpn

# Enable IP forwarding
echo -e "${GREEN}[6/7] Configuring network settings...${NC}"
echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-openvpn.conf
sysctl -p /etc/sysctl.d/99-openvpn.conf

# Configure firewall
echo -e "${GREEN}[7/7] Configuring firewall rules...${NC}"
# Get default interface
DEFAULT_IFACE=$(ip route | grep default | awk '{print $5}' | head -1)

# Add iptables rules
iptables -t nat -A POSTROUTING -s $VPN_SUBNET/$VPN_NETMASK -o $DEFAULT_IFACE -j MASQUERADE
iptables -A FORWARD -i tun0 -o $DEFAULT_IFACE -j ACCEPT
iptables -A FORWARD -i $DEFAULT_IFACE -o tun0 -m state --state RELATED,ESTABLISHED -j ACCEPT
iptables -A FORWARD -i tun0 -o tun0 -j ACCEPT

# Allow GRE protocol for PPTP
iptables -A INPUT -p gre -j ACCEPT
iptables -A OUTPUT -p gre -j ACCEPT
iptables -A FORWARD -p gre -j ACCEPT

# Allow PPTP port
iptables -A INPUT -p tcp --dport 1723 -j ACCEPT

# Save iptables rules
netfilter-persistent save

# Enable and start OpenVPN
systemctl enable openvpn@server
systemctl start openvpn@server

echo ""
echo -e "${GREEN}=== OpenVPN Server Installation Complete ===${NC}"
echo ""
echo "Server IP: $SERVER_IP"
echo "VPN Port: $VPN_PORT/$VPN_PROTO"
echo "VPN Subnet: $VPN_SUBNET/24"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Run ./create-client.sh <client_name> to create client certificates"
echo "2. Run ./install-pptp.sh to install PPTP server inside VPN"
echo ""
