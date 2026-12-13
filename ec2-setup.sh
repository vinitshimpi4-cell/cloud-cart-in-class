#!/bin/bash
# Run ONCE on the EC2 instance (Amazon Linux 2023) after SSH login:
#   bash ec2-setup.sh
set -e
sudo dnf update -y
sudo dnf install -y git docker java-21-amazon-corretto
sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
sudo dnf install -y jenkins
sudo usermod -aG docker jenkins
sudo usermod -aG docker ec2-user
sudo systemctl enable --now docker
sudo systemctl enable --now jenkins
sudo systemctl restart jenkins
sudo systemctl status jenkins --no-pager
echo "Jenkins initial admin password:"
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
