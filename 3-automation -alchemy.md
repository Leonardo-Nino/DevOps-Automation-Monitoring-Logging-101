# Automation Alchemy – Final Phase: Infrastructure Automation & CI/CD

## Overview

This phase completes the transition from **manual provisioning** to a **fully automated infrastructure and deployment workflow** using  **Vagrant** ,  **Ansible** , and  **Jenkins** . It builds upon the foundational work from [Server Sorcery 101](1-server-sorcery-readme.md) and [Infrastructure Insight](1-infrastructure-readme.md), evolving those manual setups into a scalable, repeatable process.

The goal is to enable  **reproducible** ,  **secure** , and **scalable deployments** across multiple VMs, with automated provisioning, service configuration, and CI/CD pipelines powered by Jenkins — including webhook notifications and multibranch builds.

```
+-----------------------------------------------------+
|                 Load Balancer                       |
|                10.20.30.10                          |
|         (Nginx with multiple algorithms)            |
+------+----------------+----------------+------------+
       |                |                |
+------v-----+ +---------v---------+ +---v---------------+
| App Server | |   Web Server 1    | |   Web Server 2     |
|10.20.30.20| |    10.20.30.31   | |    10.20.30.32       |
| (Backend)   | |   (Frontend)      | |   (Frontend)      |
+------------+ +-------------------+ +-------------------+
       |                |                |
       +----------------+----------------+
                        |
              +---------v---------+-------+ 
              |  Jenkins Server (CI/CD)   |
              | 10.20.30.50:8089          |
              +-------------------+-------+
```

## Tools & Concepts

### Vagrant – VM Provisioning

Used to provision and manage multiple virtual machines consistently across environments. It allowed setting up:

- Load Balancer
- App Server (backend)
- Web Server 1 & 2
- Jenkins Server (CI/CD orchestration)

Each VM is assigned specific roles and IPs, defined in the Vagrantfile. It ensures consistent environments for development, testing, and production simulation.

- Automates VM creation and network setup
- Ensures reproducible infrastructure across all machines

### Ansible – Configuration Management

Used for automating server configuration and application deployment:

- Ansible automates the setup of each server
- Security hardening (UFW, users, permissions)
- Installs Docker, Git, and other dependencies
- Clones the corresponding Git branch (per server role)
- Runs Docker Compose to deploy containers
- Manages firewall (UFW) and secure SSH access
- Installs and configures Jenkins from WAR file
- Roles are organized modularly (`common`,`netdata`,`appserver`, `webserver`and `jenkins`).
- Idempotent configuration management

### Jenkins

Used for implementing CI/CD automation:

- Git multibranch pipeline using Jenkinsfile
- Automated builds per branch (main, web1, web2, loadbalancer)
- Deployment triggered on Git changes
- Notifies via Discord Webhook for success/failure
- Jenkins installed and configured via Ansible + JCasC (Configuration-as-Code)
- Tracks Git changes and builds containerized services
- Fully automated deploy across servers

### do-it.ps1: One-Click Setup Script

The do-it.ps1 script is the automation entry point for the entire infrastructure lifecycle. It handles the creation of all virtual machines using Vagrant, installs required tools inside WSL (Ansible, SSH), and runs the Ansible playbook to provision and deploy the application across all servers.
This script allows you to go from zero to fully deployed infrastructure in one single command.

- Idempotent provisioning: Ensures servers can be reconfigured safely at any time.
- Integrated cleanup: Automatically removes stale SSH keys from known_hosts to avoid trust issues.
- Extensible: Supports retrying a single host or skipping steps for debugging and speed.

##### Usage & Flags.

   _

```poweshell
.\do-it.ps1 [-SkipVMs] [-SkipConfig] [-RetryHost <hostname>] [-Verbose] [-Destroy]
```

- SkipVMs ---------> Skips Vagrant VM creation. Useful if VMs are already running
- SkipConfig  ------> Skips Ansible configuration. Useful to test VM provisioning only.
- RetryHost-------> Only runs the Ansible playbook on a single host (e.g., webserver1). Speeds up retries.
- Verbose ---------> Prints internal debug output and resolved WSL paths/commands.
- Destroy --------> Destroys all VMs and exits. Clean reset of the entire infrastructure.

### Bonus

###### Netdata Monitoring Dashboard

 Access real-time system monitoring and performance insights for the infrastructure using Netdata:

- URL: http://10.20.30.10:19999/
- Server: Load Balancer (10.20.30.10)
- Features: CPU, memory, disk I/O, network, system load, and more.

###### Discord Deployment Notifications

Jenkins pipeline includes post-build Discord notifications to keep the team informed:

- Success Message: Sends a green ✅ update with job details after a successful deployment.
- Failure Message: Sends a red ❌ alert if the deployment fails.
- Webhook Integration: Uses secure credentials (discord-webhook-url) for safe delivery.
- Contents Include:
  -- Pipeline name
  --Build number
  --Git branch
  --Commit hash

```
Automation_Alchemy/
├── ansible/
│ ├── inventories/vms/hosts.init
│ ├── playbooks/setup.yml 
│ ├── roles/
│ │ ├── jenkins/ 
│ │ ├── appserver/ 
│ │ ├── common/
│ │ ├── loadbalancer/
│ │ ├── netdata/
│ │ └── webserver/
│ └── ansible.cfg
├── do-it.ps1 
├── vagrantfile
├── JenkinsfileExample 
```

## Access Points

- **Application Dashboard**: `http://10.20.30.10/` (Round Robin)
- **Weighted Load Balancing**: `http://10.20.30.10/weighted`
- **Least Connections**: `http://10.20.30.10/leastconn`
- **Backend API**: `http://10.20.30.20:8000/metrics`
- **Jenkins**: `http://10.20.30.50:8089/`

## Contributors

- [Leonardo Niño](https://gitea.koodsisu.fi/leonardonino)
