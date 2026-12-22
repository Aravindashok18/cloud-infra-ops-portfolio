#!/usr/bin/env bash
# Fixes the misconfigured logrotate policy that was letting /var fill up between
# weekly rotations. Adds a size cap and compression on top of the daily schedule.
# See ../runbook-disk-full-alert.md for the incident this came out of.
set -euo pipefail

APP_LOG_PATH="${1:-/var/log/app/app.log}"
LOGROTATE_CONF="/etc/logrotate.d/app"

cat > "$LOGROTATE_CONF" <<EOF
${APP_LOG_PATH} {
    daily
    maxsize 100M
    rotate 14
    compress
    delaycompress
    missingok
    notifempty
    copytruncate
}
EOF

echo "==> Wrote ${LOGROTATE_CONF}:"
cat "$LOGROTATE_CONF"

echo "==> Forcing a rotation check now to verify the config parses correctly"
logrotate --debug "$LOGROTATE_CONF"
