# Sherlock Logs ️ – Monitoring & Logging

## Overview

This phase evolves the infrastructure into a fully observable ecosystem, adding centralized monitoring and logging capabilities for complete visibility across all servers and containers.
Building upon Automation Alchemy, it introduces Prometheus + Grafana for metrics, and the ELK Stack (Elasticsearch, Logstash, Kibana) for logs—unified under one Monitoring VM.

The goal: detect, diagnose, and act on issues before they impact users.

```
                         +-------------------------------------------+
                         |        Monitoring & Logging VM            |
                         |            10.20.30.60 (monitoring)       |
                         |-------------------------------------------|
                         |  Prometheus | Grafana | Elasticsearch     |
                         |  Logstash   | Kibana                      |
                         +-------------------------------------------+
                                      ▲
       ┌──────────────────────────────┼──────────────────────────────┐
       │                              │                              │
+--------------+             +----------------+             +----------------+
| Load Balancer|             |   App Server   |             |   Web Servers  |
| 10.20.30.10  |             | 10.20.30.20    |             | 10.20.30.31/32 |
| (NGINX)      |             | (Go Backend)   |             | (Frontends)    |
+--------------+             +----------------+             +----------------+
       │                              │                              │
       └───────────────┬──────────────┴──────────────┬────────────────┘
                       │                             │
                       ▼                             ▼
               +---------------------------------------------+
               |            Jenkins Server (CI/CD)           |
               |                10.20.30.50:8090             |
               |                                             |
               +---------------------------------------------+
```

## Key Concepts

### Monitoring

Monitoring provides real-time performance visibility across all system components.

###### Tools:

- Prometheus → collects metrics from Node Exporter, cAdvisor, and the custom Go backend.
- Grafana → visualizes data and handles alerting/notifications.

###### Metrics Sources

- Node Exporter: VM-level metrics (CPU, memory, disk, network).
- cAdvisor: container-level metrics (usage, restarts).
- Backend app (/prometheus endpoint): exposes application metrics via Prometheus client.
- Blackbox exporter: probes external endpoints (HTTP, HTTPS, ICMP, TCP, DNS, etc.) to test their availability and performance, exposing the results as Prometheus metrics.

###### Grafana Visualization

###### Dashboards Created

- VM Performance Dashboard → CPU, RAM, Disk I/O, Network
- Docker Container Dashboard → container health, memory %, restart count
- Application Dashboard → response time, error rate, custom metric

###### Alerts Configured:

- CPU > 80 % (5 min)
- Memory > 90 % (5 min)
- Disk < 20 % free
- Container restarts > 3 in 15 min
- Container memory > 80 % limit
- VM unreachable

###### Bonus

- All alerts send messages to Discord via webhook integration.

### Logging

Logging enables deep visibility into system and application behavior over time.

###### Tools:

- Elasticsearch → stores and indexes logs.
- Logstash → processes and enriches incoming logs.
- Filebeat → ships logs from all VMs and containers.
- Kibana → visualizes and analyzes logs interactively.

###### Each server runs Filebeat, forwarding:

- System logs (/var/log/syslog, auth.log, kernel.log etc.)
- Docker logs (stdout, stderr of containers and more)
- Application logs from the backend

###### Dashboards

- System Logs Dashboard → filter by VM + severity
- Docker Logs Dashboard → stdout/stderr
- Session per users
- Application logs (stastus codes, request per client ip)

###### Alert Configured:

- Elasticsearch cluster yellow/red

### Bonus

###### Netdata Monitoring Dashboard

 Access real-time system monitoring and performance insights for the infrastructure using Netdata:

- URL: http://10.20.30.10:19999/
- Server: Load Balancer (10.20.30.10)
- Features: CPU, memory, disk I/O, network, system load, and more.
- Discord Notifications → unified alert channel for Prometheus and Grafana.sh

```
Automation_Alchemy/
├── ansible/
│ ├── inventories/vms/hosts.ini #     Static inventory for Ansible
│ ├── playbooks/setup.yml #
│ ├── roles/
│ │ ├── jenkins/ #
│ │ ├── appserver/ # (other roles unused here)
│ │ ├── common/
│ │ ├── loadbalancer/
│ │ ├── netdata/
│ │ ├── prometheus
│ │ ├─  filebeat
│ │ ├── elasticsearch
│ │ ├── node_exporter
│ │ ├── blackbox
│ │ ├── kibana
│ │ ├── grafana
│ │ ├── logstash
│ │ ├── cAdvisor
│ │ └── webserver/
│ └── ansible.cfg
├── do-it.ps1 # O
├── vagrantfile # VM definition
├── JenkinsfileExample # Example multibranch pipeline
├── shared-vagrant-key # Private SSH key
├── *.md # Documentation
```


## Access Points

- **Application Dashboard**: `http://10.20.30.10/` (Round Robin)
- **Weighted Load Balancing**: `http://10.20.30.10/weighted`
- **Least Connections**: `http://10.20.30.10/leastconn`
- **Backend API**: `http://10.20.30.20:8000/metrics`
- **Jenkins**: `http://10.20.30.50:8089/`
- **Bonus netdata monitoring tool:** `http://10.20.30.10:19999/` (Netdata)
- **Grafana metrics visualization & alerts**	`http://10.20.30.60:3000`
- **Prometheus raw metrics exploration**	`http://10.20.30.60:9090`
- **Kibana log visualization & search**	`http://10.20.30.60:5601`
- **Elasticsearch API Cluster status & index queries** `http://10.20.30.60:9200`

## Contributors

- [Leonardo Niño](https://gitea.koodsisu.fi/leonardonino)
