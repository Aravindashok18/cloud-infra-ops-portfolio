# Cloud Infrastructure & Operations Portfolio

Hands-on infrastructure, monitoring, and networking projects covering AWS, Azure,
Linux system administration, and network design — plus runbooks distilled from
real operations work.

## Projects

| Project | Stack | Description |
|---|---|---|
| [Multi-Cloud Deployment of a Three-Tier Web Application](multi-cloud-three-tier-deployment/) | AWS, Azure, Ubuntu Linux, Nginx, Bash | A load-balanced web tier, private database tier, and object storage tier deployed on AWS, then rebuilt on Azure for a cost/latency comparison. Includes host hardening and a self-healing health-check daemon. |
| [Linux Monitoring and Alerting Lab](linux-monitoring-alerting-lab/) | Zabbix, Ubuntu, Bash, Grafana | A 4-node monitoring stack with threshold alerting and a Grafana dashboard, plus the log-rotation fix and runbook that came out of a real disk-full incident. |
| [Segmented Small-Office Network Design](segmented-network-design/) | Cisco Packet Tracer, VLANs, DHCP, NAT, ACLs | A 3-department office network with inter-VLAN routing, DHCP, static NAT for a public web server, and ACLs enforcing cross-department isolation. |
| [Internship Runbooks](internship-runbooks/) | AWS, Azure, ITSM | Runbooks and RCA templates written during a cloud operations internship, covering VM provisioning/decommissioning and recurring service-restart failures. |

## Background

These projects were built to practice the full loop of a cloud/infra role: provision
it, secure it, monitor it, break it on purpose, and write down how to fix it next
time. Each project folder has its own README with setup steps, design notes, and
the reasoning behind the choices made.

## Internship Experience

**Cloud Operations Intern — Aspire Infotech Solutions, Chennai (Jun 2025 – Dec 2025)**

- Resolved 180+ tickets covering VM access, password resets, VPN connectivity, and
  application errors, closing 96% within the agreed SLA.
- Provisioned and decommissioned AWS EC2 and Azure Virtual Machine instances against
  approved change requests, keeping the asset inventory accurate across 45+ resources.
- Investigated recurring service restart failures through system and application
  logs, escalated with written RCA summaries, and documented 8 runbooks that let the
  L1 team close repeat issues without escalation.

See [internship-runbooks/](internship-runbooks/) for sanitized examples of that
runbook and RCA work.
