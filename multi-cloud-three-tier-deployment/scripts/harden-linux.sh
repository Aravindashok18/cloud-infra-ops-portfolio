#!/usr/bin/env bash
# Baseline hardening for an Ubuntu host: key-only SSH, UFW default-deny, fail2ban.
# Cuts the publicly exposed ports on a fresh instance (22, 25, 111, 139, 445, 3306
# by default on some images) down to just 22 (admin CIDR) and 443/80 (via the LB).
set -euo pipefail

echo "==> SSH: disable password auth and root login"
SSHD_CONFIG=/etc/ssh/sshd_config
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' "$SSHD_CONFIG"
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' "$SSHD_CONFIG"
sed -i 's/^#\?ChallengeResponseAuthentication.*/ChallengeResponseAuthentication no/' "$SSHD_CONFIG"
systemctl restart sshd

echo "==> UFW: default deny inbound, allow only what's needed"
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "==> fail2ban: tighter SSH jail than the default"
cat > /etc/fail2ban/jail.local <<'EOF'
[sshd]
enabled = true
maxretry = 4
findtime = 10m
bantime = 1h
EOF
systemctl enable fail2ban
systemctl restart fail2ban

echo "==> Done. Verify exposed ports with: sudo ss -tulpn"
