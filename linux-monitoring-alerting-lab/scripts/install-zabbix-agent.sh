#!/usr/bin/env bash
# Installs zabbix-agent2 on a monitored node and points it at the Zabbix server.
set -euo pipefail

ZABBIX_SERVER_IP="${1:?Usage: install-zabbix-agent.sh <zabbix-server-ip>}"

apt-get update -y
apt-get install -y wget gnupg2
wget -q https://repo.zabbix.com/zabbix/6.4/ubuntu/pool/main/z/zabbix-release/zabbix-release_6.4-1+ubuntu22.04_all.deb -O /tmp/zabbix-release.deb
dpkg -i /tmp/zabbix-release.deb
apt-get update -y
apt-get install -y zabbix-agent2

sed -i "s/^Server=.*/Server=${ZABBIX_SERVER_IP}/" /etc/zabbix/zabbix_agent2.conf
sed -i "s/^ServerActive=.*/ServerActive=${ZABBIX_SERVER_IP}/" /etc/zabbix/zabbix_agent2.conf
sed -i "s/^Hostname=.*/Hostname=$(hostname)/" /etc/zabbix/zabbix_agent2.conf

systemctl restart zabbix-agent2
systemctl enable zabbix-agent2

echo "==> Done. Agent registered as host '$(hostname)', reporting to ${ZABBIX_SERVER_IP}."
echo "    Add this host in the Zabbix UI and attach the 'Linux Host Monitoring - Portfolio Lab' template."
