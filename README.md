# OpenVPN and PPTP Setup for Ubuntu 20.04

This repository contains scripts to automatically set up an OpenVPN server and a PPTP server on Ubuntu 20.04.

## Prerequisites

- Ubuntu 20.04 Server
- Root access (sudo)
- Internet connection

## Installation

1. Clone this repository or copy the scripts to your server.
2. Make the scripts executable:
   ```bash
   chmod +x setup_vpn.sh create_client.sh
   ```
3. Run the setup script as root:
   ```bash
   sudo ./setup_vpn.sh
   ```

   This will:
   - Install OpenVPN, Easy-RSA, and PPTPD.
   - Configure the PKI (Public Key Infrastructure).
   - Generate server keys and certificates.
   - Configure OpenVPN server.
   - Configure PPTP server.
   - Set up IP forwarding and firewall rules.
   - Output the public IP and default PPTP credentials.

## Creating OpenVPN Clients

To generate a configuration file (`.ovpn`) for a client:

1. Run the client creation script:
   ```bash
   sudo ./create_client.sh <client_name>
   ```
   Example:
   ```bash
   sudo ./create_client.sh myphone
   ```

2. The configuration file will be generated in `~/openvpn-clients/<client_name>.ovpn`.
3. Transfer this file to your client device and import it into your OpenVPN client.

## PPTP Connection

- **Server IP:** Your server's public IP
- **Username:** `vpnuser` (default)
- **Password:** `vpnpassword` (default)

To change PPTP users, edit `/etc/ppp/chap-secrets`.

## Notes

- The setup script uses Google DNS (8.8.8.8) for clients.
- PPTP is considered less secure than OpenVPN. Use it only if necessary.
- The script assumes a standard network interface. If you have multiple or custom interfaces, check the `INTERFACE` variable detection in `setup_vpn.sh`.
