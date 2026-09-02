#!/usr/bin/env bash
# EC2 launch template + Application Load Balancer + target group + auto scaling group.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env
source ./.network-ids.env

USER_DATA=$(base64 -i "$(dirname "$0")/../scripts/cloud-init-app-tier.sh" 2>/dev/null || \
  base64 < "$(dirname "$0")/../scripts/cloud-init-app-tier.sh")

echo "==> Launch template"
LT_ID=$(aws ec2 create-launch-template \
  --launch-template-name "${PROJECT_NAME}-lt" \
  --launch-template-data "{
    \"ImageId\": \"$EC2_AMI_ID\",
    \"InstanceType\": \"$EC2_INSTANCE_TYPE\",
    \"KeyName\": \"$EC2_KEY_NAME\",
    \"SecurityGroupIds\": [\"$APP_SG\"],
    \"UserData\": \"$USER_DATA\",
    \"TagSpecifications\": [{\"ResourceType\": \"instance\", \"Tags\": [{\"Key\": \"Name\", \"Value\": \"${PROJECT_NAME}-app\"}]}]
  }" --query 'LaunchTemplate.LaunchTemplateId' --output text)

echo "==> Target group + ALB"
TG_ARN=$(aws elbv2 create-target-group --name "${PROJECT_NAME}-tg" \
  --protocol HTTP --port 80 --vpc-id "$VPC_ID" --target-type instance \
  --health-check-path "/health" --health-check-interval-seconds 30 \
  --query 'TargetGroups[0].TargetGroupArn' --output text)

ALB_ARN=$(aws elbv2 create-load-balancer --name "${PROJECT_NAME}-alb" \
  --subnets "$PUB_SUBNET_A" "$PUB_SUBNET_B" --security-groups "$ALB_SG" \
  --scheme internet-facing --type application \
  --query 'LoadBalancers[0].LoadBalancerArn' --output text)

aws elbv2 create-listener --load-balancer-arn "$ALB_ARN" --protocol HTTP --port 80 \
  --default-actions Type=forward,TargetGroupArn="$TG_ARN" >/dev/null

echo "==> Auto Scaling group across both public subnets"
aws autoscaling create-auto-scaling-group \
  --auto-scaling-group-name "${PROJECT_NAME}-asg" \
  --launch-template "LaunchTemplateId=$LT_ID,Version=\$Latest" \
  --min-size 2 --max-size 4 --desired-capacity 2 \
  --vpc-zone-identifier "$PUB_SUBNET_A,$PUB_SUBNET_B" \
  --target-group-arns "$TG_ARN" \
  --health-check-type ELB --health-check-grace-period 120

DNS_NAME=$(aws elbv2 describe-load-balancers --load-balancer-arns "$ALB_ARN" \
  --query 'LoadBalancers[0].DNSName' --output text)

echo "==> Done. Application URL: http://$DNS_NAME"
