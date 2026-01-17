#!/bin/bash
#
# List PPTP Users Script
# Shows all configured PPTP users
#

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root"
   exit 1
fi

echo -e "${GREEN}=== PPTP Users ===${NC}"
echo ""
echo "Username              IP Address"
echo "----------------------------------------"

# Read and display users (excluding comments and empty lines)
grep -v "^#" /etc/ppp/chap-secrets | grep -v "^$" | while read line; do
    USERNAME=$(echo "$line" | awk '{print $1}')
    IP=$(echo "$line" | awk '{print $4}')
    printf "%-20s  %s\n" "$USERNAME" "$IP"
done

echo ""
echo "Total users: $(grep -v "^#" /etc/ppp/chap-secrets | grep -v "^$" | wc -l)"
echo ""
