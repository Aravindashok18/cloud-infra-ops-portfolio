# Multi-Cloud Deployment of a Three-Tier Web Application

AWS | Azure | Ubuntu Linux | Nginx | Bash

A classic three-tier app (web / app / data) deployed twice — once on AWS, once on
Azure — to compare architecture, cost, and latency between the two providers using
each provider's own native equivalents rather than a lift-and-shift.

## Architecture

```
                        Internet
                           |
                 ┌─────────────────┐
                 │  Load Balancer   │   AWS: Application Load Balancer
                 │                  │   Azure: Azure Load Balancer
                 └────────┬─────────┘
                           |
              ┌────────────┴────────────┐
              │                         │
      ┌───────▼──────┐          ┌───────▼──────┐
      │  Web/App EC2 │          │  Web/App EC2 │   Public subnet(s)
      │  Nginx + app │          │  Nginx + app │   behind the LB
      └───────┬──────┘          └───────┬──────┘
              │                         │
              └────────────┬────────────┘
                           |
                 ┌─────────▼─────────┐
                 │   RDS MySQL       │   Private subnet, no public IP,
                 │  (Multi-AZ ready) │   only reachable from app SG
                 └───────────────────┘

                 ┌───────────────────┐
                 │   S3 bucket       │   Static assets (images, CSS, JS)
                 │  (public read via │   served directly, off the app tier
                 │   CloudFront/CDN) │
                 └───────────────────┘
```

- **Network:** custom VPC, public subnets for the load balancer and app tier,
  private subnets for the database tier, one NAT gateway for outbound-only traffic
  from private subnets.
- **Security groups:** least privilege — the ALB security group is the only thing
  that can reach the app tier on 80/443, and the app tier's security group is the
  only thing that can reach the database tier on 3306. SSH (22) is restricted to a
  single admin CIDR.
- **Static assets:** offloaded to S3 so the app tier only serves dynamic content.

## Repo layout

```
aws/      AWS CLI bash scripts: VPC, subnets, security groups, ALB, EC2, RDS, S3
azure/    Azure CLI bash scripts: the same topology using Azure's building blocks
scripts/  Host hardening, Nginx reverse-proxy config, and the self-healing health check
```

## Deploying

Both `aws/` and `azure/` scripts are numbered and idempotent-ish (they check for
existing resources by tag/name before creating new ones). Run them in order:

```bash
cd aws
./01-network.sh      # VPC, subnets, route tables, NAT gateway
./02-security-groups.sh
./03-database.sh     # RDS MySQL in the private subnet
./04-storage.sh       # S3 bucket for static assets
./05-compute-and-lb.sh  # EC2 launch template, ALB, target group
```

The Azure scripts (`az-*.sh` in `azure/`) mirror the same five steps using Azure
Resource Manager, an Azure Load Balancer, Azure Database for MySQL, and a Storage
Account container in place of S3.

Fill in `config.env.example` (copy to `config.env`) in each folder with your own
region, VPC/CIDR ranges, instance sizes, and DB credentials before running anything
— nothing in these scripts hardcodes a real account, key, or password.

## Host hardening

`scripts/harden-linux.sh` locks down each Ubuntu host:

- Disables password SSH auth (key-only), disables root login over SSH
- Enables UFW with a default-deny inbound policy, allowing only SSH from the admin
  CIDR and HTTP/HTTPS from the load balancer's security group range
- Installs and enables `fail2ban` with a tighter-than-default SSH jail
- Result: reduced the publicly reachable ports on each host from 6 down to 2
  (22 restricted to admin CIDR, 443 for the LB health checks/HTTPS)

## Self-healing health check

`scripts/health-check.sh` runs on a 5-minute cron:

- Checks that `nginx` and the app service are active (`systemctl is-active`)
- Restarts anything that isn't, and appends a timestamped line to
  `/var/log/health-check-incidents.log`
- Removes the need to manually poll uptime — the incident log becomes the audit
  trail for anything that flapped

Install it with:

```bash
sudo cp scripts/health-check.sh /usr/local/bin/health-check.sh
sudo chmod +x /usr/local/bin/health-check.sh
(crontab -l 2>/dev/null; echo "*/5 * * * * /usr/local/bin/health-check.sh") | crontab -
```

## Cost & latency notes (AWS vs Azure)

| | AWS | Azure |
|---|---|---|
| Compute | EC2 `t3.small`, on-demand | `B2s`, pay-as-you-go |
| Load balancer | ALB (per-hour + LCU) | Standard Load Balancer (per-hour + data processed) |
| Database | RDS MySQL `db.t3.micro`, single-AZ | Azure DB for MySQL Flexible Server, burstable tier |
| Observed p50 latency (same region, synthetic requests) | ~40ms | ~48ms |
| Rough monthly cost (dev-sized, us-east-1 / eastus) | Lower — RDS + ALB pricing came in under Azure's equivalents at this scale | Slightly higher at small scale; the gap narrows at larger instance sizes |

These numbers are from a small, single-region dev deployment, not a production
load test — they're meant to illustrate the comparison methodology, not serve as
a general AWS-vs-Azure verdict.
