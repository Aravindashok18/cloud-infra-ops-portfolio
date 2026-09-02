#!/usr/bin/env bash
# VM scale set behind an Azure Load Balancer, the Azure equivalent of the ASG + ALB.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

echo "==> Public IP + Load Balancer"
az network public-ip create --resource-group "$RESOURCE_GROUP" \
  --name "${PROJECT_NAME}-pip" --sku Standard >/dev/null

az network lb create --resource-group "$RESOURCE_GROUP" \
  --name "${PROJECT_NAME}-lb" --sku Standard \
  --public-ip-address "${PROJECT_NAME}-pip" \
  --frontend-ip-name "${PROJECT_NAME}-frontend" \
  --backend-pool-name "${PROJECT_NAME}-backend" >/dev/null

az network lb probe create --resource-group "$RESOURCE_GROUP" --lb-name "${PROJECT_NAME}-lb" \
  --name "http-health" --protocol Http --port 80 --path "/health" >/dev/null

az network lb rule create --resource-group "$RESOURCE_GROUP" --lb-name "${PROJECT_NAME}-lb" \
  --name "http-rule" --protocol Tcp --frontend-port 80 --backend-port 80 \
  --frontend-ip-name "${PROJECT_NAME}-frontend" --backend-pool-name "${PROJECT_NAME}-backend" \
  --probe-name "http-health" >/dev/null

echo "==> VM scale set (app tier)"
az vmss create \
  --resource-group "$RESOURCE_GROUP" \
  --name "${PROJECT_NAME}-vmss" \
  --image "$VM_IMAGE" \
  --vm-sku "$VM_SIZE" \
  --instance-count 2 \
  --admin-username "$VM_ADMIN_USERNAME" \
  --ssh-key-values "$SSH_PUBLIC_KEY_PATH" \
  --vnet-name "${PROJECT_NAME}-vnet" \
  --subnet "public-subnet" \
  --nsg "${PROJECT_NAME}-app-nsg" \
  --lb "${PROJECT_NAME}-lb" \
  --backend-pool-name "${PROJECT_NAME}-backend" \
  --custom-data ../scripts/cloud-init-app-tier.sh >/dev/null

PIP=$(az network public-ip show --resource-group "$RESOURCE_GROUP" \
  --name "${PROJECT_NAME}-pip" --query 'ipAddress' --output tsv)

echo "==> Done. Application URL: http://$PIP"
