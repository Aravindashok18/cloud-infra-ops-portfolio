#!/usr/bin/env bash
# NSGs mirroring the AWS security group layout: LB -> App -> DB, admin-only SSH.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

echo "==> App tier NSG (HTTP from anywhere via LB, SSH from admin CIDR only)"
az network nsg create --resource-group "$RESOURCE_GROUP" --name "${PROJECT_NAME}-app-nsg" >/dev/null

az network nsg rule create --resource-group "$RESOURCE_GROUP" --nsg-name "${PROJECT_NAME}-app-nsg" \
  --name "AllowHTTP" --priority 100 --direction Inbound --access Allow --protocol Tcp \
  --destination-port-ranges 80 --source-address-prefixes '*' >/dev/null

az network nsg rule create --resource-group "$RESOURCE_GROUP" --nsg-name "${PROJECT_NAME}-app-nsg" \
  --name "AllowAdminSSH" --priority 110 --direction Inbound --access Allow --protocol Tcp \
  --destination-port-ranges 22 --source-address-prefixes "$ADMIN_CIDR" >/dev/null

az network nsg rule create --resource-group "$RESOURCE_GROUP" --nsg-name "${PROJECT_NAME}-app-nsg" \
  --name "DenyAllInbound" --priority 4096 --direction Inbound --access Deny --protocol '*' \
  --destination-port-ranges '*' --source-address-prefixes '*' >/dev/null

echo "==> DB tier NSG (MySQL only from the app subnet)"
az network nsg create --resource-group "$RESOURCE_GROUP" --name "${PROJECT_NAME}-db-nsg" >/dev/null

az network nsg rule create --resource-group "$RESOURCE_GROUP" --nsg-name "${PROJECT_NAME}-db-nsg" \
  --name "AllowMySQLFromAppSubnet" --priority 100 --direction Inbound --access Allow --protocol Tcp \
  --destination-port-ranges 3306 --source-address-prefixes "$PUBLIC_SUBNET_CIDR" >/dev/null

az network nsg rule create --resource-group "$RESOURCE_GROUP" --nsg-name "${PROJECT_NAME}-db-nsg" \
  --name "DenyAllInbound" --priority 4096 --direction Inbound --access Deny --protocol '*' \
  --destination-port-ranges '*' --source-address-prefixes '*' >/dev/null

echo "==> Associating NSGs with subnets"
az network vnet subnet update --resource-group "$RESOURCE_GROUP" --vnet-name "${PROJECT_NAME}-vnet" \
  --name "public-subnet" --network-security-group "${PROJECT_NAME}-app-nsg" >/dev/null
az network vnet subnet update --resource-group "$RESOURCE_GROUP" --vnet-name "${PROJECT_NAME}-vnet" \
  --name "private-subnet" --network-security-group "${PROJECT_NAME}-db-nsg" >/dev/null

echo "==> Done."
