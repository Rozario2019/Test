#!/bin/bash
#
# Remove PPTP User Script
# Removes a user from PPTP server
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
if [ -z "$1" ]; then
    echo -e "${RED}Usage: $0 <username>${NC}"
    echo "Example: $0 user1"
    exit 1
fi

USERNAME="$1"

# Check if user exists
if ! grep -q "^$USERNAME " /etc/ppp/chap-secrets; then
    echo -e "${RED}User '$USERNAME' not found!${NC}"
    exit 1
fi

# Remove user from chap-secrets
sed -i "/^$USERNAME /d" /etc/ppp/chap-secrets

echo -e "${GREEN}User '$USERNAME' removed successfully!${NC}"
