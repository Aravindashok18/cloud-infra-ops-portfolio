#!/usr/bin/env bash
# Least-privilege security groups: ALB -> App -> DB, plus a narrow admin-SSH rule.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env
source ./.network-ids.env

echo "==> ALB security group (public HTTP/HTTPS only)"
ALB_SG=$(aws ec2 create-security-group --group-name "${PROJECT_NAME}-alb-sg" \
  --description "ALB: public HTTP/HTTPS" --vpc-id "$VPC_ID" --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id "$ALB_SG" --protocol tcp --port 80 --cidr 0.0.0.0/0 >/dev/null
aws ec2 authorize-security-group-ingress --group-id "$ALB_SG" --protocol tcp --port 443 --cidr 0.0.0.0/0 >/dev/null

echo "==> App tier security group (only from ALB, plus admin SSH)"
APP_SG=$(aws ec2 create-security-group --group-name "${PROJECT_NAME}-app-sg" \
  --description "App/web tier: traffic from ALB only, SSH from admin CIDR" --vpc-id "$VPC_ID" \
  --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id "$APP_SG" --protocol tcp --port 80 \
  --source-group "$ALB_SG" >/dev/null
aws ec2 authorize-security-group-ingress --group-id "$APP_SG" --protocol tcp --port 22 \
  --cidr "$ADMIN_CIDR" >/dev/null

echo "==> Database tier security group (only from app tier)"
DB_SG=$(aws ec2 create-security-group --group-name "${PROJECT_NAME}-db-sg" \
  --description "RDS: MySQL from app tier only" --vpc-id "$VPC_ID" --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id "$DB_SG" --protocol tcp --port 3306 \
  --source-group "$APP_SG" >/dev/null

cat >> .network-ids.env <<EOF
ALB_SG=$ALB_SG
APP_SG=$APP_SG
DB_SG=$DB_SG
EOF

echo "==> Done. Security group IDs appended to .network-ids.env"
