#!/bin/bash
#
# VPN Status Script
# Shows status of OpenVPN and PPTP servers
#

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== VPN Server Status ===${NC}"
echo ""

# OpenVPN Status
echo -e "${YELLOW}OpenVPN Server:${NC}"
if systemctl is-active --quiet openvpn@server; then
    echo -e "  Status: ${GREEN}Running${NC}"
else
    echo -e "  Status: ${RED}Stopped${NC}"
fi

# Show OpenVPN connections
if [ -f /var/log/openvpn/openvpn-status.log ]; then
    OVPN_CLIENTS=$(grep -c "^10.8.0" /var/log/openvpn/openvpn-status.log 2>/dev/null || echo "0")
    echo "  Connected clients: $OVPN_CLIENTS"
fi

echo ""

# PPTP Status
echo -e "${YELLOW}PPTP Server:${NC}"
if systemctl is-active --quiet pptpd; then
    echo -e "  Status: ${GREEN}Running${NC}"
else
    echo -e "  Status: ${RED}Stopped${NC}"
fi

# Show active PPTP connections
PPTP_CLIENTS=$(ip addr show | grep -c "ppp[0-9]" 2>/dev/null || echo "0")
echo "  Active connections: $PPTP_CLIENTS"

echo ""

# Network interfaces
echo -e "${YELLOW}Network Interfaces:${NC}"
echo ""

# TUN interface (OpenVPN)
if ip link show tun0 &>/dev/null; then
    TUN_IP=$(ip addr show tun0 | grep "inet " | awk '{print $2}')
    echo "  tun0 (OpenVPN): $TUN_IP"
else
    echo "  tun0 (OpenVPN): Not active"
fi

# PPP interfaces (PPTP)
for ppp in $(ip link show 2>/dev/null | grep "ppp[0-9]" | awk -F': ' '{print $2}'); do
    PPP_IP=$(ip addr show $ppp | grep "inet " | awk '{print $2}')
    echo "  $ppp (PPTP): $PPP_IP"
done

echo ""

# IP Forwarding
echo -e "${YELLOW}System Settings:${NC}"
IP_FORWARD=$(cat /proc/sys/net/ipv4/ip_forward)
if [ "$IP_FORWARD" == "1" ]; then
    echo -e "  IP Forwarding: ${GREEN}Enabled${NC}"
else
    echo -e "  IP Forwarding: ${RED}Disabled${NC}"
fi

echo ""
