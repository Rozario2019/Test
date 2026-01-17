#!/bin/bash
#
# VPN Uninstall Script
# Removes OpenVPN and PPTP servers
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

echo -e "${RED}=== VPN Uninstall ===${NC}"
echo ""
echo -e "${YELLOW}This will remove OpenVPN and PPTP servers and all configurations.${NC}"
echo ""
read -p "Are you sure you want to continue? (y/N): " confirm

if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

echo ""

# Stop services
echo -e "${GREEN}[1/5] Stopping services...${NC}"
systemctl stop openvpn@server 2>/dev/null || true
systemctl stop pptpd 2>/dev/null || true
systemctl disable openvpn@server 2>/dev/null || true
systemctl disable pptpd 2>/dev/null || true

# Remove packages
echo -e "${GREEN}[2/5] Removing packages...${NC}"
apt-get remove --purge -y openvpn pptpd 2>/dev/null || true
apt-get autoremove -y

# Remove configurations
echo -e "${GREEN}[3/5] Removing configurations...${NC}"
rm -rf /etc/openvpn
rm -rf /root/openvpn-clients
rm -f /etc/ppp/pptpd-options.backup
rm -f /etc/pptpd.conf.backup

# Reset IP forwarding
echo -e "${GREEN}[4/5] Resetting network settings...${NC}"
rm -f /etc/sysctl.d/99-openvpn.conf
sysctl -w net.ipv4.ip_forward=0

# Clean iptables rules
echo -e "${GREEN}[5/5] Cleaning firewall rules...${NC}"
iptables -t nat -F
iptables -F FORWARD
netfilter-persistent save

echo ""
echo -e "${GREEN}=== Uninstall Complete ===${NC}"
echo ""
echo "OpenVPN and PPTP have been removed."
echo ""
