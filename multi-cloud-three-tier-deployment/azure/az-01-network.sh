#!/usr/bin/env bash
# Resource group + VNet with a public and private subnet, mirroring the AWS VPC layout.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

echo "==> Resource group"
az group create --name "$RESOURCE_GROUP" --location "$AZURE_LOCATION" >/dev/null

echo "==> Virtual network + subnets"
az network vnet create \
  --resource-group "$RESOURCE_GROUP" \
  --name "${PROJECT_NAME}-vnet" \
  --address-prefix "$VNET_CIDR" \
  --subnet-name "public-subnet" \
  --subnet-prefix "$PUBLIC_SUBNET_CIDR" >/dev/null

az network vnet subnet create \
  --resource-group "$RESOURCE_GROUP" \
  --vnet-name "${PROJECT_NAME}-vnet" \
  --name "private-subnet" \
  --address-prefix "$PRIVATE_SUBNET_CIDR" >/dev/null

echo "==> Done. VNet ${PROJECT_NAME}-vnet created with public/private subnets."
