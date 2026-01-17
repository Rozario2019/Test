#!/bin/bash
#
# OpenVPN Client Certificate Generator
# Creates client certificates and .ovpn configuration file
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
OPENVPN_DIR="/etc/openvpn"
EASY_RSA_DIR="/etc/openvpn/easy-rsa"
CLIENTS_DIR="/root/openvpn-clients"
VPN_PORT="1194"
VPN_PROTO="udp"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}"
   exit 1
fi

# Check for client name argument
if [ -z "$1" ]; then
    echo -e "${RED}Usage: $0 <client_name>${NC}"
    echo "Example: $0 client1"
    exit 1
fi

CLIENT_NAME="$1"

# Get server public IP
SERVER_IP=$(curl -s ifconfig.me || curl -s icanhazip.com || curl -s ipecho.net/plain)
if [ -z "$SERVER_IP" ]; then
    read -p "Could not detect public IP. Please enter server IP: " SERVER_IP
fi

echo -e "${GREEN}=== Creating OpenVPN Client: $CLIENT_NAME ===${NC}"
echo ""

# Create clients directory
mkdir -p "$CLIENTS_DIR"

# Generate client certificate
cd "$EASY_RSA_DIR"
./easyrsa gen-req "$CLIENT_NAME" nopass
echo -e "yes\n" | ./easyrsa sign-req client "$CLIENT_NAME"

# Create client .ovpn file
echo -e "${GREEN}Creating .ovpn configuration file...${NC}"

cat > "$CLIENTS_DIR/$CLIENT_NAME.ovpn" << EOF
# OpenVPN Client Configuration
# Client: $CLIENT_NAME
# Server: $SERVER_IP

client
dev tun
proto $VPN_PROTO
remote $SERVER_IP $VPN_PORT
resolv-retry infinite
nobind

persist-key
persist-tun

remote-cert-tls server
cipher AES-256-CBC
auth SHA256
key-direction 1

verb 3

# Embedded certificates below

<ca>
$(cat "$OPENVPN_DIR/ca.crt")
</ca>

<cert>
$(cat "$EASY_RSA_DIR/pki/issued/$CLIENT_NAME.crt")
</cert>

<key>
$(cat "$EASY_RSA_DIR/pki/private/$CLIENT_NAME.key")
</key>

<tls-auth>
$(cat "$OPENVPN_DIR/ta.key")
</tls-auth>
EOF

chmod 600 "$CLIENTS_DIR/$CLIENT_NAME.ovpn"

echo ""
echo -e "${GREEN}=== Client Configuration Created ===${NC}"
echo ""
echo "Client config file: $CLIENTS_DIR/$CLIENT_NAME.ovpn"
echo ""
echo -e "${YELLOW}Transfer this file securely to the client device.${NC}"
echo ""
echo "After connecting to OpenVPN, the client can connect to PPTP:"
echo "  PPTP Server: 10.8.0.1"
echo "  PPTP Username: vpnuser"
echo "  PPTP Password: (as configured in /etc/ppp/chap-secrets)"
echo ""
