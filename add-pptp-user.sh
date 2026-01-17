#!/bin/bash
#
# Add PPTP User Script
# Adds a new user to PPTP server
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}"
   exit 1
fi

# Check arguments
if [ -z "$1" ] || [ -z "$2" ]; then
    echo -e "${RED}Usage: $0 <username> <password> [static_ip]${NC}"
    echo ""
    echo "Examples:"
    echo "  $0 user1 MySecretPassword"
    echo "  $0 user2 MySecretPassword 10.99.99.100"
    exit 1
fi

USERNAME="$1"
PASSWORD="$2"
STATIC_IP="${3:-*}"

# Check if user already exists
if grep -q "^$USERNAME " /etc/ppp/chap-secrets; then
    echo -e "${YELLOW}User '$USERNAME' already exists. Updating password...${NC}"
    sed -i "/^$USERNAME /d" /etc/ppp/chap-secrets
fi

# Add user to chap-secrets
echo "$USERNAME  pptpd  $PASSWORD  $STATIC_IP" >> /etc/ppp/chap-secrets

echo -e "${GREEN}User '$USERNAME' added successfully!${NC}"
echo ""
echo "Username: $USERNAME"
echo "Password: $PASSWORD"
if [ "$STATIC_IP" != "*" ]; then
    echo "Static IP: $STATIC_IP"
else
    echo "IP: Dynamic (from pool)"
fi
echo ""
