#!/bin/bash

# VPN Setup Script for Ubuntu 20.04
# Installs and configures OpenVPN and PPTPD

set -e

# Configuration Variables
VPN_PORT=1194
VPN_PROTOCOL=udp
VPN_NET="10.8.0.0"
VPN_MASK="255.255.255.0"
PPTP_LOCAL="192.168.0.1"
PPTP_REMOTE="192.168.0.100-200"

# Detect public IP and Interface
PUBLIC_IP=$(curl -s https://api.ipify.org)
INTERFACE=$(ip route get 8.8.8.8 | awk -- '{print $5}')

echo "Detected Interface: $INTERFACE"
echo "Detected Public IP: $PUBLIC_IP"

# Check root
if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root" 
   exit 1
fi

# Update and Install
echo "Installing OpenVPN, Easy-RSA, and PPTPD..."
rm -rf ~/openvpn-ca
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y openvpn easy-rsa pptpd iptables-persistent

# --- OpenVPN Setup ---
echo "Configuring OpenVPN..."
make-cadir ~/openvpn-ca
cd ~/openvpn-ca

# Initialize PKI
./easyrsa init-pki
echo "openvpn-ca" | ./easyrsa build-ca nopass
./easyrsa gen-req server nopass
echo "yes" | ./easyrsa sign-req server server
./easyrsa gen-dh
openvpn --genkey --secret ta.key

# Copy certificates and keys
cp pki/ca.crt pki/private/server.key pki/issued/server.crt pki/dh.pem ta.key /etc/openvpn/

# Create server.conf
cat > /etc/openvpn/server.conf <<EOF
port $VPN_PORT
proto $VPN_PROTOCOL
dev tun
ca ca.crt
cert server.crt
key server.key
dh dh.pem
auth SHA256
tls-auth ta.key 0
topology subnet
server $VPN_NET $VPN_MASK
ifconfig-pool-persist ipp.txt
push "redirect-gateway def1 bypass-dhcp"
push "dhcp-option DNS 8.8.8.8"
push "dhcp-option DNS 8.8.4.4"
keepalive 10 120
cipher AES-256-CBC
user nobody
group nogroup
persist-key
persist-tun
status openvpn-status.log
verb 3
explicit-exit-notify 1
EOF

# Enable OpenVPN
systemctl start openvpn@server
systemctl enable openvpn@server

# --- PPTPD Setup ---
echo "Configuring PPTPD..."

# Configure pptpd.conf
cat >> /etc/pptpd.conf <<EOF
localip $PPTP_LOCAL
remoteip $PPTP_REMOTE
EOF

# Configure pptpd-options
cat >> /etc/ppp/pptpd-options <<EOF
ms-dns 8.8.8.8
ms-dns 8.8.4.4
EOF

# Create a default user (user: vpnuser, pass: vpnpassword)
echo "vpnuser pptpd vpnpassword *" >> /etc/ppp/chap-secrets

# Restart PPTPD
systemctl restart pptpd

# --- Networking ---
echo "Configuring Networking..."

# Enable IP Forwarding
sed -i 's/#net.ipv4.ip_forward=1/net.ipv4.ip_forward=1/' /etc/sysctl.conf
sysctl -p

# Configure IPTables
# OpenVPN Rules
iptables -A INPUT -i $INTERFACE -p $VPN_PROTOCOL --dport $VPN_PORT -j ACCEPT
iptables -A INPUT -i tun0 -j ACCEPT
iptables -A FORWARD -i tun0 -o $INTERFACE -j ACCEPT
iptables -A FORWARD -i $INTERFACE -o tun0 -j ACCEPT
iptables -t nat -A POSTROUTING -s $VPN_NET/24 -o $INTERFACE -j MASQUERADE

# PPTPD Rules
iptables -A INPUT -i $INTERFACE -p tcp --dport 1723 -j ACCEPT
iptables -A INPUT -i $INTERFACE -p gre -j ACCEPT
iptables -t nat -A POSTROUTING -o $INTERFACE -j MASQUERADE

# Save Rules
netfilter-persistent save

echo "Setup Complete!"
echo "OpenVPN Server is running on $PUBLIC_IP:$VPN_PORT"
echo "PPTP Server is running on $PUBLIC_IP:1723"
echo "PPTP Default User: vpnuser / vpnpassword"
