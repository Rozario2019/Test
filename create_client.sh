#!/bin/bash

# Script to generate OpenVPN client configuration

if [ -z "$1" ]; then
    echo "Usage: ./create_client.sh <client_name>"
    exit 1
fi

CLIENT_NAME=$1
OUTPUT_DIR=~/openvpn-clients
mkdir -p $OUTPUT_DIR

cd ~/openvpn-ca
./easyrsa gen-req $CLIENT_NAME nopass
echo "yes" | ./easyrsa sign-req client $CLIENT_NAME

# Get needed file contents
CA_CERT=$(cat pki/ca.crt)
CLIENT_CERT=$(sed -n '/BEGIN CERTIFICATE/,/END CERTIFICATE/p' < pki/issued/$CLIENT_NAME.crt)
CLIENT_KEY=$(cat pki/private/$CLIENT_NAME.key)
TA_KEY=$(cat ta.key)

PUBLIC_IP=$(curl -s https://api.ipify.org)
VPN_PORT=1194

# Generate .ovpn file
cat > $OUTPUT_DIR/$CLIENT_NAME.ovpn <<EOF
client
dev tun
proto udp
remote $PUBLIC_IP $VPN_PORT
resolv-retry infinite
nobind
persist-key
persist-tun
remote-cert-tls server
auth SHA256
cipher AES-256-CBC
ignore-unknown-option block-outside-dns
verb 3

<ca>
$CA_CERT
</ca>

<cert>
$CLIENT_CERT
</cert>

<key>
$CLIENT_KEY
</key>

<tls-auth>
$TA_KEY
</tls-auth>
key-direction 1
EOF

echo "Client configuration generated at $OUTPUT_DIR/$CLIENT_NAME.ovpn"
