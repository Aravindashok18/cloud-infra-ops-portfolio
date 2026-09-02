#!/usr/bin/env bash
# Azure Database for MySQL Flexible Server, private access only from the app subnet.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

echo "==> Azure Database for MySQL Flexible Server"
az mysql flexible-server create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$MYSQL_SERVER_NAME" \
  --location "$AZURE_LOCATION" \
  --admin-user "$DB_ADMIN_USERNAME" \
  --admin-password "$DB_ADMIN_PASSWORD" \
  --sku-name Standard_B1ms \
  --tier Burstable \
  --storage-size 32 \
  --vnet "${PROJECT_NAME}-vnet" \
  --subnet "private-subnet" \
  --public-access Disabled \
  --high-availability Disabled >/dev/null

az mysql flexible-server db create \
  --resource-group "$RESOURCE_GROUP" \
  --server-name "$MYSQL_SERVER_NAME" \
  --database-name "$DB_NAME" >/dev/null

echo "==> Done. MySQL server $MYSQL_SERVER_NAME is only reachable from within the VNet."
