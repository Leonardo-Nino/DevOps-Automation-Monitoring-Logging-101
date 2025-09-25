# Infrastructure Insight 🧐

## Introduction & Architecture

This project is a continuation of [Server Sorcery 101](1-server_sorcery_readme.md), building upon the secure virtual infrastructure previously established. While the previous project focused on security hardening and network setup, Infrastructure Insight adds containerized application deployment and monitoring capabilities.

The infrastructure has been extended with a backup server and implemented a complete containerized application stack with load balancing algorithms.

```
+-----------------------------------------------------+
|                 Load Balancer                       |
|                192.168.33.10                        |
|         (Nginx with multiple algorithms)            |
+------+----------------+----------------+------------+
       |                |                |
+------v-----+ +---------v---------+ +---v---------------+
| App Server | |   Web Server 1    | |   Web Server 2    |
|192.168.33.20| |   192.168.33.31   | |   192.168.33.32   |
| (Backend)   | |   (Frontend)      | |   (Frontend)      |
+------------+ +-------------------+ +-------------------+
       |                |                |
       +----------------+----------------+
                        |
              +---------v---------+
              |   Backup Server   |
              |  192.168.33.40    |
              +-------------------+
```

## Key Concepts

### Containerization

Containers package applications with all dependencies into lightweight, portable units. Unlike VMs that virtualize entire operating systems, containers share the host OS kernel while isolating applications.

**Benefits:**

- Consistent environments across development and production
- Fast startup times and resource efficiency
- Easy scaling and deployment
- Simplified dependency management

### Application Architecture

The diagnostic application uses a microservices approach:

- **Backend (Go)**: Collects system metrics via REST API
- **Frontend (HTML/JS)**: Displays metrics in a user-friendly dashboard
- **Load Balancer**: Distributes traffic across frontend instances

### Load Balancing

Distributes incoming traffic across multiple servers to prevent overload and ensure high availability. This implementation includes three algorithms accessible via different routes.

## Phase 1: Prepare Servers for Containerization

**Concept**: Install Docker across all servers and configure networking for container communication.

**Install Docker Engine on all VMs**

```bash
# Connect to each server
ssh devops@<server-ip>  # Using your secured SSH connection

# Update package lists
sudo apt update

# Install dependencies
sudo apt install -y apt-transport-https ca-certificates curl software-properties-common gnupg

# Add Docker's official GPG key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Add Docker repository
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Update package database with Docker packages
sudo apt update

# Install Docker
sudo apt install -y docker-ce docker-ce-cli containerd.io

# Start and enable Docker service
sudo systemctl start docker
sudo systemctl enable docker

# Verify Docker installation
sudo docker --version
sudo docker run hello-world
```

**Configure Docker networking with custom bridge networks**

```bash
# Create a custom Docker network for your applications
docker network create --driver bridge app-network
# Verify network creation
docker network ls
```

**Update firewall rules for container traffic**

```bash
# Add devops user to docker group
sudo usermod -aG docker devops

# Apply the new group membership
newgrp docker

# Verify docker commands work without sudo
docker run hello-world
```

## Phase 2: Application Development

**Concept**: Build a diagnostic application that displays real-time system metrics.

**Backend (Go)**:

- Collects CPU, memory, disk usage, and system information
- Provides `/metrics` endpoint with JSON responses
- Uses `gopsutil` library for system data collection

**Frontend (HTML/JS)**:

- Responsive dashboard displaying server metrics
- Real-time updates every 30 seconds
- Progress bars and detailed information cards

## Phase 3: Containerization

**Concept**: Package applications into Docker containers for consistent deployment.

**Backend Container**:

- Multi-stage Dockerfile using Go alpine image
- Exposes port 8000 for API access
- Minimal Alpine Linux base for security

**Frontend Container**:

- Nginx alpine image serving static files
- Exposes port 80 for web traffic
- Contains HTML, CSS, and JavaScript files

```bash
# Build and run containers
docker build -t backend .
docker build -t frontend .
docker-compose up -d
```

## Phase 4: Deploy and Configure

**Concept**: Deploy containers across the infrastructure and configure load balancing.

**Deployment Strategy**:

- Backend container on Application Server (192.168.33.20:8000)
- Frontend containers on Web Servers (192.168.33.31:80, 192.168.33.32:80)
- Load balancer distributes traffic between web servers

**Load Balancer Configuration**:

- Nginx reverse proxy with upstream server pools
- Health checks and proper header forwarding
- Multiple algorithm implementations

## Phase 5: Backup Implementation

**Concept**: Automated backup system for application data and configurations.

**Backup Strategy**:

- Weekly full backups of `/home/devops` and `/etc` directories
- Individual server backups with rsync and SSH
- Compressed archives with date stamps
- Automatic cleanup of old backups (4-week retention)

```bash
# Weekly backup script
./backup-script.sh
tar -tzf /home/devops/backups/loadbalancer_weekly_backup_2025-06-05.tar.gz | head -10
# Demonstration restore
./demo-backend-restore.sh
```

## Phase 6: Load Balancing Algorithms

**Concept**: Implement different traffic distribution strategies for various use cases.

### Round Robin (Default - `/`)

**How it works**: Distributes requests sequentially across servers
**Use case**: When servers have similar capacity
**Access**: `http://192.168.33.10/`

### Weighted Round Robin (`/weighted`)

**How it works**: Distributes based on server weights (3:1 ratio)
**Use case**: When servers have different capabilities
**Access**: `http://192.168.33.10/weighted`

### Least Connections (`/leastconn`)

**How it works**: Routes to server with fewest active connections
**Use case**: For applications with varying request processing times
**Access**: `http://192.168.33.10/leastconn`

## Project Structure

```
infrastructure-insight/
├── backend/
│   ├── main.go
│   ├── handlers/metrics.go
│   ├── models/models.go
│   ├── services/services.go
│   ├── Dockerfile
│   └── docker-compose.yml
├── frontend/
│   ├── index.html
│   ├── script.js
│   ├── styles.css
│   ├── Dockerfile
│   └── docker-compose.yml
├── loadbalancer/
│   ├── nginx.conf
│   └── docker-compose.yml
├── backup/
│   ├── backup-script.sh
│   └── demo-backend-restore.sh
└── README.md
```

## Access Points

- **Application Dashboard**: `http://192.168.33.10/` (Round Robin)
- **Weighted Load Balancing**: `http://192.168.33.10/weighted`
- **Least Connections**: `http://192.168.33.10/leastconn`
- **Backend API**: `http://192.168.33.20:8000/metrics`

## Contributors

- [Leonardo Niño](https://gitea.koodsisu.fi/leonardonino)
