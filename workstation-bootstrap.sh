#!/bin/bash
set -euo pipefail

# Adding repo and Installing and Enabling Docker
dnf -y install dnf-plugins-core
dnf config-manager --add-repo https://download.docker.com/linux/rhel/docker-ce.repo
dnf -y install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
usermod -aG docker ec2-user

# Installing eksctl
ARCH=amd64
PLATFORM="$(uname -s)_${ARCH}"

curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_${PLATFORM}.tar.gz"

# Verify checksum
curl -sL "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_checksums.txt" \
  | grep "eksctl_${PLATFORM}.tar.gz$" \
  | sha256sum --check

tar -xzf "eksctl_${PLATFORM}.tar.gz" -C /tmp && rm -f "eksctl_${PLATFORM}.tar.gz"
install -m 0755 /tmp/eksctl /usr/local/bin/eksctl && rm -f /tmp/eksctl

# Installing kubectl
K8S_VERSION="$(curl -L -s https://dl.k8s.io/release/stable.txt)"
curl -sLO "https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/amd64/kubectl"
curl -sLO "https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/amd64/kubectl.sha256"
echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm -f kubectl kubectl.sha256

# Installing aws session manager 
sudo dnf install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
sudo systemctl enable --now amazon-ssm-agent

# Ensure /usr/local/bin is in PATH for root
export PATH="/usr/local/bin:$PATH"

kubectl version --client
eksctl version
docker version
