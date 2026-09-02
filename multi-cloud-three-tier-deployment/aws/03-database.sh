#!/usr/bin/env bash
# RDS MySQL instance in the private subnets, reachable only from the app tier SG.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env
source ./.network-ids.env

echo "==> DB subnet group (private subnets only)"
aws rds create-db-subnet-group \
  --db-subnet-group-name "${PROJECT_NAME}-db-subnet-group" \
  --db-subnet-group-description "Private subnets for ${PROJECT_NAME} RDS" \
  --subnet-ids "$PRIV_SUBNET_A" "$PRIV_SUBNET_B" >/dev/null

echo "==> RDS MySQL instance (no public access)"
aws rds create-db-instance \
  --db-instance-identifier "${PROJECT_NAME}-db" \
  --db-instance-class "$DB_INSTANCE_CLASS" \
  --engine mysql \
  --master-username "$DB_USERNAME" \
  --master-user-password "$DB_PASSWORD" \
  --allocated-storage "$DB_ALLOCATED_STORAGE_GB" \
  --db-name "$DB_NAME" \
  --vpc-security-group-ids "$DB_SG" \
  --db-subnet-group-name "${PROJECT_NAME}-db-subnet-group" \
  --no-publicly-accessible \
  --backup-retention-period 7 \
  --storage-encrypted >/dev/null

echo "==> Waiting for RDS to become available (this takes several minutes)..."
aws rds wait db-instance-available --db-instance-identifier "${PROJECT_NAME}-db"

ENDPOINT=$(aws rds describe-db-instances --db-instance-identifier "${PROJECT_NAME}-db" \
  --query 'DBInstances[0].Endpoint.Address' --output text)
echo "DB_ENDPOINT=$ENDPOINT" >> .network-ids.env
echo "==> RDS endpoint: $ENDPOINT (private — only reachable from the app tier SG)"
