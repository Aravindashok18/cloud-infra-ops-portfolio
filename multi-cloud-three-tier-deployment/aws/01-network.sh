#!/usr/bin/env bash
# Creates a custom VPC with two public subnets, two private subnets,
# an internet gateway, a NAT gateway, and the route tables tying it together.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

tag() { echo "Key=Name,Value=$1"; }

echo "==> Creating VPC ($VPC_CIDR)"
VPC_ID=$(aws ec2 create-vpc --cidr-block "$VPC_CIDR" --region "$AWS_REGION" \
  --tag-specifications "ResourceType=vpc,Tags=[$(tag "${PROJECT_NAME}-vpc")]" \
  --query 'Vpc.VpcId' --output text)
aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-support
aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames

echo "==> Creating subnets"
PUB_SUBNET_A=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$PUBLIC_SUBNET_A_CIDR" \
  --availability-zone "$AVAILABILITY_ZONE_A" \
  --tag-specifications "ResourceType=subnet,Tags=[$(tag "${PROJECT_NAME}-public-a")]" \
  --query 'Subnet.SubnetId' --output text)
PUB_SUBNET_B=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$PUBLIC_SUBNET_B_CIDR" \
  --availability-zone "$AVAILABILITY_ZONE_B" \
  --tag-specifications "ResourceType=subnet,Tags=[$(tag "${PROJECT_NAME}-public-b")]" \
  --query 'Subnet.SubnetId' --output text)
PRIV_SUBNET_A=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$PRIVATE_SUBNET_A_CIDR" \
  --availability-zone "$AVAILABILITY_ZONE_A" \
  --tag-specifications "ResourceType=subnet,Tags=[$(tag "${PROJECT_NAME}-private-a")]" \
  --query 'Subnet.SubnetId' --output text)
PRIV_SUBNET_B=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$PRIVATE_SUBNET_B_CIDR" \
  --availability-zone "$AVAILABILITY_ZONE_B" \
  --tag-specifications "ResourceType=subnet,Tags=[$(tag "${PROJECT_NAME}-private-b")]" \
  --query 'Subnet.SubnetId' --output text)

echo "==> Internet gateway + NAT gateway"
IGW_ID=$(aws ec2 create-internet-gateway \
  --tag-specifications "ResourceType=internet-gateway,Tags=[$(tag "${PROJECT_NAME}-igw")]" \
  --query 'InternetGateway.InternetGatewayId' --output text)
aws ec2 attach-internet-gateway --vpc-id "$VPC_ID" --internet-gateway-id "$IGW_ID"

EIP_ALLOC=$(aws ec2 allocate-address --domain vpc --query 'AllocationId' --output text)
NAT_GW_ID=$(aws ec2 create-nat-gateway --subnet-id "$PUB_SUBNET_A" --allocation-id "$EIP_ALLOC" \
  --tag-specifications "ResourceType=natgateway,Tags=[$(tag "${PROJECT_NAME}-natgw")]" \
  --query 'NatGateway.NatGatewayId' --output text)
echo "    waiting for NAT gateway to become available..."
aws ec2 wait nat-gateway-available --nat-gateway-ids "$NAT_GW_ID"

echo "==> Route tables"
PUB_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" \
  --tag-specifications "ResourceType=route-table,Tags=[$(tag "${PROJECT_NAME}-public-rt")]" \
  --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id "$PUB_RT" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" >/dev/null
aws ec2 associate-route-table --route-table-id "$PUB_RT" --subnet-id "$PUB_SUBNET_A" >/dev/null
aws ec2 associate-route-table --route-table-id "$PUB_RT" --subnet-id "$PUB_SUBNET_B" >/dev/null

PRIV_RT=$(aws ec2 create-route-table --vpc-id "$VPC_ID" \
  --tag-specifications "ResourceType=route-table,Tags=[$(tag "${PROJECT_NAME}-private-rt")]" \
  --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id "$PRIV_RT" --destination-cidr-block 0.0.0.0/0 --nat-gateway-id "$NAT_GW_ID" >/dev/null
aws ec2 associate-route-table --route-table-id "$PRIV_RT" --subnet-id "$PRIV_SUBNET_A" >/dev/null
aws ec2 associate-route-table --route-table-id "$PRIV_RT" --subnet-id "$PRIV_SUBNET_B" >/dev/null

# Persist resource IDs for the later scripts
cat > .network-ids.env <<EOF
VPC_ID=$VPC_ID
PUB_SUBNET_A=$PUB_SUBNET_A
PUB_SUBNET_B=$PUB_SUBNET_B
PRIV_SUBNET_A=$PRIV_SUBNET_A
PRIV_SUBNET_B=$PRIV_SUBNET_B
IGW_ID=$IGW_ID
NAT_GW_ID=$NAT_GW_ID
EOF

echo "==> Done. Resource IDs saved to .network-ids.env"
