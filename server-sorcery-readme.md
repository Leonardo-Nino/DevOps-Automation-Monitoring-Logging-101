# Server Sorcery 101 🧙‍♂️

## Introduction & Architecture

This project implements a small virtualized infrastructure with four servers, configured with security hardening and proper networking. The setup mimics a production environment for a tech startup.

```
     +-----------------------------------------------------+
      |                 Load Balancer                       |
      |                192.168.33.10                        |
      |  +-----------+  +-----------+  +---------------+    |
      |  | Firewall  |  | Fail2Ban  |  | WireGuard VPN |    |
      |  | (UFW)     |  |           |  | 10.8.0.1      |    |
      |  +-----------+  +-----------+  +---------------+    |
      +------+----------------+----------------+------------+
             |                |                |
             |                |                |
+------------v-----+ +---------v---------+ +---v---------------+
|  Application     | |   Web Server 1    | |   Web Server 2    |
|  Server          | |                   | |                   |
|  192.168.33.20   | |   192.168.33.31   | |   192.168.33.32   |
| +-------------+  | | +-------------+   | | +-------------+   |
| |WireGuard VPN|  | | |WireGuard VPN|   | | |WireGuard VPN|   |
| |  10.8.0.2   |  | | |  10.8.0.3   |   | | |  10.8.0.4   |   |
| +-------------+  | | +-------------+   | | +-------------+   |
+------------------+ +-------------------+ +-------------------+
```

## Day 1: VM Setup & Environment Decisions

### What is a VM, and why use virtualization?

A Virtual Machine (VM) is an emulation of a computer system that provides the functionality of a physical computer. Virtualization offers several advantages:

- **Resource efficiency** - Run multiple servers on one physical machine
- **Isolation** - Each VM operates independently with its own OS
- **Consistency** - Create identical environments for testing and production
- **Snapshots** - Save system state for easy recovery if problems occur

### Tools evaluation and decisions

I evaluated multiple virtualization options:

- **VirtualBox**: Free, open-source, with good Vagrant integration
- **VMware**: Professional solution, but costs €80/month for Vagrant integration
- **Hyper-V**: Windows native, but less flexible for this project

**Decision**: Chose VirtualBox due to free Vagrant integration, despite colleagues mentioning "

### Installation steps

```bash
# Install required tools
# Installed VirtualBox
# Installed Vagrant for Windows
```

### Project creation

```bash
mkdir Server_Sorcery_101
touch Vagrantfile
```

### First attempt with Vagrant

```bash
vagrant up  # Create/start VMs
```

### Problem #1: Vagrant accessibility in WSL

Problem: Couldn't access Vagrant from the bash console
Decision process: I needed Vagrant to be accessible from WSL bash

```bash
# Created alias in WSL to access Windows Vagrant
echo "alias vagrant='/mnt/c/\"Program Files\"/Vagrant/bin/vagrant.exe'" >> ~/.bashrc
```

The solution worked well, but created VM access issues later.

### Testing Vagrant commands

```bash
vagrant up   # Create/start VMs (took 5-10 minutes each)
vagrant halt # Stop all VMs
vagrant up   # Start again to verify
```

### Problem #2: VM authentication failures

Problem: Unable to access VMs from PowerShell or Bash
Workaround: Used VirtualBox GUI interface to manage VMs initially
Conclusion: Need to investigate proper SSH access

## Day 2: Fixing VM Access & Network Configuration

### Major environment change

After struggling with VM access in WSL, I decided to move the project to a pure Windows environment. This eliminated the nested virtualization issues.

**Decision**: Removed VMs and recreated them in Windows environment using the same commands

### Testing VM connectivity

```bash
# Connect to loadbalancer
vagrant ssh loadbalancer

# Test ping to all servers
ping -c 3 192.168.33.20  # appserver
ping -c 3 192.168.33.31  # webserver1
ping -c 3 192.168.33.32  # webserver2
```

All connectivity tests were successful, confirming proper network configuration.

### Network configuration concept

The VMs use a private network (192.168.33.0/24) for internal communication. This provides:

- **Isolation**: Internal servers aren't directly exposed to external networks
- **Predictable addressing**: Static IPs ensure consistent connectivity
- **Security**: Communication occurs on a private network segment

### Creating dedicated administrative users

Best practice: Create a dedicated admin user (devops) instead of using root

```bash
# Check VM status
vagrant status

# Access each server
vagrant ssh servername

# Create dedicated user
sudo adduser devops

# Add to sudo group for admin privileges
sudo usermod -aG sudo devops

# Verify creation
id devops
```

### Problem #3: Kernel panic

Problem: Encountered "kernel panic" trying to access appserver
Solution: Restarted the problematic VM

```bash
vagrant halt appserver
vagrant up appserver
```

This issue demonstrated the importance of properly restarting VMs after configuration changes.

## Day 3: SSH Security Implementation

### SSH key authentication concept

SSH keys are more secure than passwords because:

- **Cryptographic strength**: Keys are significantly longer than passwords (2048+ bits vs typically <100 bits)
- **No transmission**: Private key never leaves your machine
- **Resistance to attacks**: Immune to dictionary and brute force attacks
- **Automation friendly**: Can be used in scripts without interactive login

### Generating SSH key pair

```bash
# Generate Ed25519 key (more secure than older RSA keys)
ssh-keygen -t ed25519 -C "devops-key"
```

### Problem #4: SSH key deployment

Problem: Direct key copying failed with "Permission denied"
Root cause: SSH server configuration wasn't set up for password authentication
Solution: Manual key deployment process

```bash
# Manual SSH key setup on each server
vagrant ssh <servername>
sudo su - devops
mkdir -p ~/.ssh
chmod 700 ~/.ssh
touch ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
# Copy key from: type $env:USERPROFILE\.ssh\id_ed25519.pub
nano ~/.ssh/authorized_keys  # Paste key here
```

### SSH hardening configuration

```bash
sudo nano /etc/ssh/sshd_config
```

Edited the following key security parameters:

- **Protocol 2**: Only use the secure SSH protocol version
- **PermitRootLogin no**: Block direct root login (critical security measure)
- **PasswordAuthentication no**: Force key-based authentication only
- **ChallengeResponseAuthentication no**: Disable alternative authentication
- **AllowUsers devops**: Explicitly allow only our admin user
- **PermitEmptyPasswords no**: Block empty password logins
- **StrictModes yes**: Check file permissions before accepting login
- **MaxAuthTries 4**: Limit login attempts to prevent brute force
- **PubkeyAuthentication yes**: Enable key-based login
- **ClientAliveInterval 300, ClientAliveCountMax 2**: Auto-disconnect idle sessions

### SSH security considerations

These changes dramatically improve security by:

1. Eliminating password-based attack vectors
2. Restricting access to specific users
3. Preventing direct root access
4. Limiting persistent connections
5. Enforcing modern protocol standards

## Day 4: Network Interface Management & Firewall

### Network interfaces in Linux

Each server has several network interfaces:

- **lo**: Loopback interface (127.0.0.1) for internal communication
- **enp0s3**: NAT interface for internet access
- **enp0s8**: Host-only interface for VM-to-VM communication

```bash
# Connect to server
ssh devops@VM_IP

# Show network interfaces
ip link show
```

### Firewall security concept

A firewall controls traffic flow based on predefined rules, acting as a barrier between trusted and untrusted networks. The principle of "default deny" with explicit allows creates a more secure posture than trying to block specific threats.
UFW (Uncomplicated Firewall)

### Load Balancer firewall configuration

```bash
ssh devops@192.168.33.10
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow http
sudo ufw allow https
sudo ufw enable
sudo ufw status verbose
```

### Application Server firewall configuration

```bash
ssh devops@192.168.33.20
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow from 192.168.33.0/24 to any port 8080
sudo ufw enable
sudo ufw status verbose
```

### Web Servers firewall configuration

```bash
# For both web servers
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow from 192.168.33.10 to any port 80
sudo ufw allow from 192.168.33.10 to any port 443
sudo ufw enable
sudo ufw status verbose
```

### Security architecture decisions

The firewall configuration implements security zoning:

- **Load balancer**: Only server exposed to external traffic
- **App server**: Only accessible from internal network
- **Web servers**: Only accessible from load balancer

This tiered approach limits attack surface by restricting communication paths.

## Day 5: File Permission Security

### Umask explained

Umask controls default permissions for new files and directories by masking out (removing) permissions from the default creation permissions:

- Files start with permission 666 (rw-rw-rw-)
- Directories start with permission 777 (rwxrwxrwx)

A umask value specifies which permissions to remove:

- **0**: Keep all permissions
- **1**: Remove execute
- **2**: Remove write
- **4**: Remove read
- **7**: Remove all (read+write+execute)

The three digits in umask apply to owner, group, and others, respectively.

### Setting secure umask

```bash
# Connect to server
ssh devops@VM_IP

# Check current umask
umask  # Default was 0002

# Set more secure umask in .bashrc
nano ~/.bashrc  # Add to end: umask 027

# Apply and verify
source ~/.bashrc
umask  # New value: 0027
```

### Security impact of umask 027

With umask 027:

- **Owner**: No restrictions (full rwx)
- **Group**: Write permission removed (r-x)
- **Others**: All permissions removed (---)

This restrictive setting prevents accidental information disclosure and limits the impact of compromised accounts.

## Day 6: Automatic Security Updates

### Vulnerability management concept

Unpatched systems are one of the most common attack vectors. Automatic updates help mitigate this risk by:

- Reducing the time between patch release and application
- Eliminating human delay in applying critical fixes
- Ensuring consistent patching across all systems
- Decreasing administrative overhead

### Configuring automatic updates

```bash
ssh devops@VM_IP
sudo apt update
sudo apt install unattended-upgrades apt-listchanges -y
sudo dpkg-reconfigure -plow unattended-upgrades
cat /etc/apt/apt.conf.d/20auto-upgrades
sudo unattended-upgrades --dry-run --debug
sudo apt update && sudo apt list --upgradable
```

### Update configuration decisions

I configured unattended-upgrades to:

- Automatically install security updates
- Not automatically reboot (to avoid unexpected downtime)
- Keep update logs for tracking

This balanced security needs with operational stability.

## Day 7: Extra Security - Intrusion Prevention

### Intrusion prevention concept

Intrusion Prevention Systems (IPS) add an intelligent layer to security by:

- **Monitoring**: Watching for suspicious activity patterns
- **Detection**: Identifying potential attacks based on signatures or behavior
- **Prevention**: Automatically blocking malicious activity
- **Notification**: Alerting administrators about security events

### Fail2Ban implementation

I chose Fail2Ban from the available options because:

- Well-documented and widely supported
- Easy to configure with sensible defaults
- Lightweight resource requirements
- Flexible jail system for different services

```bash
ssh devops@VM_IP
sudo apt update
sudo apt install fail2ban -y
sudo cp /etc/fail2ban/jail.conf /etc/fail2ban/jail.local
sudo systemctl start fail2ban
sudo systemctl enable fail2ban
sudo nano /etc/fail2ban/jail.local
sudo systemctl status fail2ban
sudo fail2ban-client status
sudo fail2ban-client status sshd
ssh wronguser@192.168.33.10    #test

```

### Fail2Ban configuration details

Key settings modified:

```
bantime = 3600     # Ban duration in seconds (1 hour)
findtime = 600     # Time window to find failures (10 minutes)
maxretry = 5       # Failed attempts before banning
ignoreip = 127.0.0.1/8 192.168.33.0/24  # Never ban these IPs

[sshd]
enabled = true
filter = sshd
maxretry = 3       # Stricter for SSH (critical service)
bantime = 3600
```

### Real-time monitoring with Netdata

Monitoring is crucial for:

- **Detecting anomalies**: Identifying unusual behavior that might indicate compromise
- **Performance tracking**: Ensuring systems operate efficiently
- **Resource planning**: Understanding utilization patterns
- **Troubleshooting**: Diagnosing issues when they occur

```bash
ssh devops@VM_IP
sudo apt update
sudo apt install -y curl
curl https://get.netdata.cloud/kickstart.sh > /tmp/netdata-kickstart.sh && sh /tmp/netdata-kickstart.sh
sudo ufw allow from 192.168.33.0/24 to any port 19999
```

Netdata provides real-time metrics with per-second granularity and minimal overhead, viewable at: `http://VM_IP:19999`

## Day 8: Secure Communication with VPN

### VPN security concept

A VPN (Virtual Private Network) creates an encrypted tunnel between systems, ensuring:

- **Confidentiality**: Data can't be read if intercepted
- **Integrity**: Data can't be modified in transit
- **Authentication**: Ensures endpoints are who they claim to be
- **Encapsulation**: Wraps original packets inside encrypted ones

### WireGuard vs traditional VPNs

I chose WireGuard because it offers:

- **Simplicity**: ~4,000 lines of code vs 100,000+ for OpenVPN
- **Performance**: Significantly faster than IPsec or OpenVPN
- **Modern cryptography**: State-of-the-art algorithms
- **Easier configuration**: Simpler setup than alternatives

### WireGuard implementation

```bash
# On all servers
ssh devops@VM_IP
sudo apt update
sudo apt install -y wireguard
sudo mkdir -p /etc/wireguard/keys
sudo chmod 700 /etc/wireguard/keys
wg genkey | sudo tee /etc/wireguard/keys/private.key | wg pubkey | sudo tee /etc/wireguard/keys/public.key
sudo chmod 600 /etc/wireguard/keys/private.key
```

### Network architecture decision

I configured the load balancer as the WireGuard server with other systems as clients, creating a hub-and-spoke VPN topology. This centralized approach simplifies management and routing.

### Load Balancer (server) configuration

```bash
sudo cat /etc/wireguard/keys/private.key   # copy the Pkey
sudo nano /etc/wireguard/wg0.conf
```

Configuration:

```
[Interface]
Address = 10.8.0.1/24    # VPN IP address   
ListenPort = 51820       # WireGuard port
PrivateKey = ${PRIVATE_KEY}

# Enable packet forwarding between interfaces
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o enp0s3 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o enp0s3 -j MASQUERADE

[Peer] # appserver
PublicKey = ${CLIENT_PUBKEY}
AllowedIPs = 10.8.0.2/32

[Peer] # webserver1
PublicKey = ${CLIENT_PUBKEY}
AllowedIPs = 10.8.0.3/32

[Peer] # webserver2
PublicKey = ${CLIENT_PUBKEY}
AllowedIPs = 10.8.0.4/32
```

### Client configuration (example for Application Server)

```
[Interface]
Address = 10.8.0.2/24    # VPN IP address  10.8.0.3/24 (w1) 10.8.0.4/24(w2) 
PrivateKey = ${PRIVATE_KEY}

[Peer]
PublicKey = [LOADBALANCER_PUBLIC_KEY]
Endpoint = 192.168.33.10:51820
AllowedIPs = 10.8.0.0/24
PersistentKeepalive = 25  # Maintain connection through NAT
```

### IP forwarding for VPN routing

```bash
# On load balancer to enable routing
sudo bash -c "echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.conf"
sudo sysctl -p
sudo ufw allow 51820/udp

# On all servers
sudo systemctl enable wg-quick@wg0
sudo systemctl start wg-quick@wg0
```

### Testing VPN connectivity

```bash
# From appserver
ping -c 3 10.8.0.1  # loadbalancer
ping -c 3 10.8.0.3  # webserver1
ping -c 3 10.8.0.4  # webserver2
```

## Security Measures Summary

1. **Access Control**

   - Non-root admin user (devops)
   - SSH key authentication only
   - Root login disabled
   - SSH protocol v2 only
   - Restricted user access (AllowUsers)
2. **Network Security**

   - UFW firewall with restrictive rules
   - Default deny policy
   - Service-specific access rules
   - WireGuard VPN for encrypted communication
3. **System Hardening**

   - Automatic security updates
   - Secure file permissions (umask 027)
   - Unused network interfaces disabled
   - Fail2Ban for intrusion prevention
4. **Monitoring**

   - Netdata for real-time performance monitoring
   - System logs for security events
   - Failed login attempt tracking

## Contributors

- [Leonardo Niño](https://gitea.koodsisu.fi/leonardonino)
