#!/usr/bin/env bash
# Cloud-init / user-data script run on first boot of each app-tier instance.
# Installs Nginx, drops in the reverse-proxy config, and applies host hardening.
set -euo pipefail

apt-get update -y
apt-get install -y nginx ufw fail2ban

# A minimal health endpoint the load balancer can poll.
mkdir -p /var/www/html
cat > /var/www/html/health <<'EOF'
OK
EOF

cp "$(dirname "$0")/nginx-app.conf" /etc/nginx/sites-available/app.conf 2>/dev/null || true
ln -sf /etc/nginx/sites-available/app.conf /etc/nginx/sites-enabled/app.conf 2>/dev/null || true
rm -f /etc/nginx/sites-enabled/default
systemctl enable nginx
systemctl restart nginx

bash "$(dirname "$0")/harden-linux.sh" || true

cp "$(dirname "$0")/health-check.sh" /usr/local/bin/health-check.sh 2>/dev/null || true
chmod +x /usr/local/bin/health-check.sh 2>/dev/null || true
(crontab -l 2>/dev/null; echo "*/5 * * * * /usr/local/bin/health-check.sh") | crontab -
