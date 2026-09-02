#!/usr/bin/env bash
# Storage account + blob container for static assets (the Azure equivalent of the S3 bucket).
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

echo "==> Storage account: $STORAGE_ACCOUNT_NAME"
az storage account create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$STORAGE_ACCOUNT_NAME" \
  --location "$AZURE_LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 >/dev/null

az storage container create \
  --account-name "$STORAGE_ACCOUNT_NAME" \
  --name "static-assets" \
  --public-access blob >/dev/null

echo "==> Done. Static asset base URL:"
echo "    https://${STORAGE_ACCOUNT_NAME}.blob.core.windows.net/static-assets/"
