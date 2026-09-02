# Linux Monitoring and Alerting Lab

Zabbix | Ubuntu | Bash | Grafana

A 4-node monitoring stack tracking CPU, memory, disk usage, and service uptime
across a small Linux fleet, with threshold-based email alerts and a Grafana
dashboard on top of Zabbix's data.

## Topology

```
┌────────────────────┐        ┌──────────────────────┐
│  zabbix-server      │◄──────►│  MySQL (Zabbix DB)    │
│  + Zabbix web UI    │        └──────────────────────┘
└─────────┬───────────┘
          │  (Zabbix agent traffic, port 10050/10051)
   ┌──────┼──────────────┬──────────────┐
   │      │              │              │
┌──▼──┐ ┌─▼───┐      ┌───▼──┐      ┌────▼─┐
│node1│ │node2│      │node3 │      │grafana│
└─────┘ └─────┘      └──────┘      └──────┘
```

- `zabbix-server`: Zabbix server + web frontend, backed by MySQL
- `node1`–`node3`: monitored Ubuntu hosts running `zabbix-agent2`
- `grafana`: Grafana with the Zabbix data source plugin, reading straight from
  the Zabbix server's API for dashboards

## What's monitored

| Metric | Trigger threshold | Alert |
|---|---|---|
| CPU utilization | > 85% for 5 minutes | Email to on-call |
| Memory utilization | > 90% for 5 minutes | Email to on-call |
| Disk usage (`/`, `/var`) | > 85% | Email to on-call |
| Service uptime (nginx, mysql, ssh) | Service down | Immediate email |

See [`zabbix/templates/linux-host-template.yaml`](zabbix/templates/linux-host-template.yaml)
for the exact item/trigger definitions, importable directly into Zabbix under
**Data collection → Templates → Import**.

## Setup

```bash
# On zabbix-server
sudo scripts/install-zabbix-server.sh

# On each monitored node
sudo scripts/install-zabbix-agent.sh <zabbix-server-ip>
```

Then import `zabbix/templates/linux-host-template.yaml` in the Zabbix UI, attach
it to each host, and import `grafana/zabbix-overview-dashboard.json` into Grafana
after adding the Zabbix data source (Grafana → Connections → Data sources →
Zabbix, pointing at `http://<zabbix-server>/api_jsonrpc.php`).

## Incident: recurring disk-full alerts

The disk-usage trigger on `node2` kept firing every few days despite the app not
growing. Root cause: `logrotate` was configured to rotate the app's log weekly
with no size-based rotation and no compression, so a single verbose day (e.g. an
upstream outage causing retry-log spam) could fill `/var` between rotations.

**Fix** — `scripts/fix-logrotate.sh` installs a corrected logrotate config that
rotates on both a daily schedule *and* a 100MB size cap, compresses rotated logs,
and keeps 14 days of history instead of 4 weeks of uncompressed logs.

**Runbook** — [`runbook-disk-full-alert.md`](runbook-disk-full-alert.md) documents
the full triage and fix so the next disk-full page can be closed in minutes
instead of hours of log spelunking.
