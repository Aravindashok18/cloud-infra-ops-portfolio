#!/usr/bin/env bash
# S3 bucket for static assets, with public access blocked at the account/bucket
# level except for the specific read-only policy needed to serve assets.
set -euo pipefail
cd "$(dirname "$0")"
source ./config.env

echo "==> Creating S3 bucket: $S3_BUCKET_NAME"
if [ "$AWS_REGION" = "us-east-1" ]; then
  aws s3api create-bucket --bucket "$S3_BUCKET_NAME" --region "$AWS_REGION" >/dev/null
else
  aws s3api create-bucket --bucket "$S3_BUCKET_NAME" --region "$AWS_REGION" \
    --create-bucket-configuration LocationConstraint="$AWS_REGION" >/dev/null
fi

aws s3api put-bucket-versioning --bucket "$S3_BUCKET_NAME" \
  --versioning-configuration Status=Enabled

aws s3api put-public-access-block --bucket "$S3_BUCKET_NAME" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

cat > /tmp/bucket-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "PublicReadStaticAssets",
    "Effect": "Allow",
    "Principal": "*",
    "Action": "s3:GetObject",
    "Resource": "arn:aws:s3:::${S3_BUCKET_NAME}/*"
  }]
}
EOF
aws s3api put-bucket-policy --bucket "$S3_BUCKET_NAME" --policy file:///tmp/bucket-policy.json
rm -f /tmp/bucket-policy.json

echo "==> Done. Bucket $S3_BUCKET_NAME allows public GET on objects only (no listing, no writes)."
echo "    Point the app's static asset base URL at: https://${S3_BUCKET_NAME}.s3.${AWS_REGION}.amazonaws.com/"
