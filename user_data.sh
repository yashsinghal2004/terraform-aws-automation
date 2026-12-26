#!/bin/bash
set -euxo pipefail

dnf install -y httpd

# Amazon Linux 2023 requires a session token for instance metadata (IMDSv2).
TOKEN=$(curl -sSf -X PUT http://169.254.169.254/latest/api/token \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")

metadata() {
  curl -sSf -H "X-aws-ec2-metadata-token: $TOKEN" \
    "http://169.254.169.254/latest/meta-data/$1"
}

INSTANCE_ID=$(metadata instance-id)
AZ=$(metadata placement/availability-zone)

cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Terraform AWS Project</title>
</head>
<body>
  <h1>Terraform AWS Project</h1>
  <p>Instance ID: <strong>$INSTANCE_ID</strong></p>
  <p>Availability Zone: <strong>$AZ</strong></p>
</body>
</html>
HTML

systemctl enable --now httpd
