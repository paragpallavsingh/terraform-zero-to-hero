#!/bin/bash

dnf install -y httpd

TOKEN=$(curl -X PUT \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 21600" \
  -s http://169.254.169.254/latest/api/token)

INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" \
  -s http://169.254.169.254/latest/meta-data/instance-id)

cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html>
<head>
  <title>Terraform Web Server 2</title>
</head>
<body>
  <h1>Terraform Project Server 2</h1>
  <h2>Instance ID: $INSTANCE_ID</h2>
  <p>Welcome to the Terraform training project.</p>
</body>
</html>
HTML

systemctl enable httpd
systemctl start httpd
