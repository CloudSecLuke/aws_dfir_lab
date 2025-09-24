#!/bin/bash
set -euxo pipefail

# Install Amazon CloudWatch Agent & SSM for remote management
yum update -y
amazon-linux-extras enable epel
yum install -y amazon-ssm-agent amazon-cloudwatch-agent
systemctl enable amazon-ssm-agent && systemctl start amazon-ssm-agent

# Install DFIR tooling prerequisites
yum install -y git python3
pip3 install --upgrade awscli

# Placeholder hook for scenario-specific payloads
cat <<'EOT' >/usr/local/bin/lab-marker
#!/bin/bash
echo "dfir-lab" > /var/tmp/lab-marker
EOT
chmod +x /usr/local/bin/lab-marker

/usr/local/bin/lab-marker
