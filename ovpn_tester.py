import click
import re
import socket
import sys
from colorama import init, Fore, Style

init(autoreset=True)

class OVPNConfig:
    def __init__(self, filepath):
        self.filepath = filepath
        self.content = ""
        self.config = {}
        self.security_issues = []
        self.remotes = []

    def load(self):
        try:
            with open(self.filepath, 'r') as f:
                self.content = f.read()
        except FileNotFoundError:
            print(f"{Fore.RED}Error: File {self.filepath} not found.")
            sys.exit(1)

    def parse(self):
        lines = self.content.split('\n')
        for line in lines:
            line = line.strip()
            if not line or line.startswith('#') or line.startswith(';'):
                continue
            
            parts = line.split()
            key = parts[0]
            value = ' '.join(parts[1:]) if len(parts) > 1 else None
            
            if key == 'remote':
                # remote host [port] [proto]
                self.remotes.append(parts[1:])
            else:
                self.config[key] = value

    def check_security(self):
        # Check Ciphers
        weak_ciphers = ['BF-CBC', 'DES-CBC', 'RC2-CBC', 'RC2-64-CBC']
        cipher = self.config.get('cipher')
        if cipher in weak_ciphers:
            self.security_issues.append(f"Weak Cipher detected: {cipher}")
        elif not cipher:
             self.security_issues.append("No explicit cipher defined (default might be weak BF-CBC in older versions).")

        # Check Auth
        weak_auths = ['none'] # MD5 is weak but common
        auth = self.config.get('auth')
        if auth and auth.lower() in weak_auths:
            self.security_issues.append(f"Weak or no authentication algorithm: {auth}")

        # Check TLS Auth
        if 'tls-auth' not in self.config and 'tls-crypt' not in self.config:
            self.security_issues.append("Missing 'tls-auth' or 'tls-crypt' (HMAC firewall) - prone to DoS and port scanning.")

        # Check for inline certificates (good for portability, but ensure they exist)
        if '<ca>' not in self.content:
            self.security_issues.append("No inline CA certificate found (might be external file).")
        
        # Check for user/pass
        if 'auth-user-pass' in self.config:
            val = self.config['auth-user-pass']
            if val and not val.startswith('/'): # If it's a file
                pass # checking if it's a file path could be done, but keeping it simple
            else:
                # If no file is specified, it prompts user. 
                pass

        # Check for compression (VORACLE attack)
        if 'comp-lzo' in self.config or 'compress' in self.config:
             self.security_issues.append("Compression enabled ('comp-lzo' or 'compress'). This is vulnerable to the VORACLE attack.")

    def check_connectivity(self):
        results = []
        for remote in self.remotes:
            host = remote[0]
            port = 1194 # default
            proto = 'udp'
            
            if len(remote) > 1:
                port = int(remote[1])
            if len(remote) > 2:
                proto = remote[2].lower()
            elif 'proto' in self.config:
                proto = self.config['proto'].lower().split('-')[0] # handle udp6/tcp-client

            print(f"{Fore.CYAN}Testing connectivity to {host}:{port} ({proto})...")
            
            try:
                sock_type = socket.SOCK_STREAM if 'tcp' in proto else socket.SOCK_DGRAM
                sock = socket.socket(socket.AF_INET, sock_type)
                sock.settimeout(3.0)
                
                if 'tcp' in proto:
                    result = sock.connect_ex((host, port))
                    if result == 0:
                        results.append(f"{Fore.GREEN}[+] {host}:{port} (TCP) is OPEN")
                    else:
                        results.append(f"{Fore.RED}[-] {host}:{port} (TCP) is CLOSED/FILTERED")
                else:
                    # UDP connection check
                    # Sending a generic packet. 
                    # Note: If 'tls-auth' is enabled on server, it will drop this silently.
                    try:
                        # Attempting a simplified OpenVPN Hard Reset packet (Opcode 1, Key ID 0) => 0x38 (Opcode 7?) No, Hard Reset is 1.
                        # P_CONTROL_HARD_RESET_CLIENT_V2 is opcode 7 in newer versions?
                        # Actually, P_CONTROL_HARD_RESET_CLIENT_V2 is 7.
                        # Opcode 7 << 3 = 56 = 0x38.
                        # Plus 8 bytes random session ID.
                        # plus 0 (packet ID array len)
                        
                        # Just sending empty bytes is usually enough to verify we can SEND.
                        sock.sendto(b'\x38' + b'\x00'*8, (host, port))
                        results.append(f"{Fore.YELLOW}[?] {host}:{port} (UDP) - Packet sent.")
                        results.append(f"{Fore.YELLOW}    Note: UDP servers with 'tls-auth' drop unauthenticated packets silently.")
                        results.append(f"{Fore.YELLOW}    Lack of response does not strictly mean CLOSED for OpenVPN UDP.")
                    except Exception as e:
                         results.append(f"{Fore.RED}[-] {host}:{port} (UDP) - Failed to send: {e}")
                
                sock.close()
            except Exception as e:
                results.append(f"{Fore.RED}[-] Error connecting to {host}:{port}: {e}")
        
        return results

@click.command()
@click.argument('ovpn_file', type=click.Path(exists=True))
def main(ovpn_file):
    """
    Simple OVPN Pentester / Analyzer
    
    Analyzes OpenVPN configuration files for security weaknesses and checks basic server reachability.
    """
    print(f"{Style.BRIGHT}Analyze OVPN File: {ovpn_file}{Style.RESET_ALL}\n")
    
    config = OVPNConfig(ovpn_file)
    config.load()
    config.parse()
    
    config.check_security()
    
    if config.security_issues:
        print(f"{Fore.YELLOW}Security Issues Found:")
        for issue in config.security_issues:
            print(f"  - {issue}")
    else:
        print(f"{Fore.GREEN}No obvious configuration weaknesses found.")
    
    print("\n" + "="*30 + "\n")
    
    if config.remotes:
        conn_results = config.check_connectivity()
        for res in conn_results:
            print(res)
    else:
        print(f"{Fore.RED}No remote server defined in config.")

if __name__ == '__main__':
    main()
