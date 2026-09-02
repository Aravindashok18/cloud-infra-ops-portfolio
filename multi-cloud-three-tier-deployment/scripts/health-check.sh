#!/usr/bin/env bash
# Runs on a 5-minute cron. Restarts any watched service that isn't active and
# appends a line to the incident log — removes the need for manual uptime checks.
set -uo pipefail

LOG_FILE="/var/log/health-check-incidents.log"
SERVICES=("nginx" "app")   # add/remove services to watch here

timestamp() { date '+%Y-%m-%d %H:%M:%S'; }

for svc in "${SERVICES[@]}"; do
  if ! systemctl is-active --quiet "$svc"; then
    echo "$(timestamp) [WARN] $svc is down, restarting" >> "$LOG_FILE"
    if systemctl restart "$svc"; then
      echo "$(timestamp) [OK]   $svc restarted successfully" >> "$LOG_FILE"
    else
      echo "$(timestamp) [FAIL] $svc failed to restart, needs manual attention" >> "$LOG_FILE"
    fi
  fi
done
