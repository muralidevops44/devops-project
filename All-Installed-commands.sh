#!/bin/bash
# ---------- System update ----------
sudo dnf update -y

# ---------- Git ----------
sudo dnf install -y git

# ---------- Docker ----------
sudo dnf install -y docker
sudo systemctl enable --now docker
sudo usermod -aG docker ec2-user

# ---------- AWS CLI v2 ----------
sudo dnf install -y unzip
curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -q -o /tmp/awscliv2.zip -d /tmp
sudo /tmp/aws/install --update

# ---------- Java 17 + Jenkins ----------
sudo dnf install -y java-17-amazon-corretto
sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
sudo dnf install -y jenkins
sudo usermod -aG docker jenkins
sudo systemctl enable --now jenkins

# ---------- Trivy ----------
cat <<'EOF' | sudo tee /etc/yum.repos.d/trivy.repo
[trivy]
name=Trivy repository
baseurl=https://aquasecurity.github.io/trivy-repo/rpm/releases/$basearch/
gpgcheck=1
enabled=1
gpgkey=https://aquasecurity.github.io/trivy-repo/rpm/public.key
EOF
sudo dnf install -y trivy

# ---------- Kernel settings for SonarQube ----------
sudo sysctl -w vm.max_map_count=524288
sudo sysctl -w fs.file-max=131072
echo "vm.max_map_count=524288" | sudo tee -a /etc/sysctl.conf
echo "fs.file-max=131072" | sudo tee -a /etc/sysctl.conf

# ---------- SonarQube (Docker) ----------
sudo docker run -d --name sonarqube \
  --restart unless-stopped \
  -p 9000:9000 \
  -v sonarqube_data:/opt/sonarqube/data \
  -v sonarqube_extensions:/opt/sonarqube/extensions \
  -v sonarqube_logs:/opt/sonarqube/logs \
  sonarqube:community

# ---------- Verify ----------
git --version
sudo docker --version
aws --version
java -version
trivy --version
sudo systemctl status jenkins --no-pager
sudo docker ps

# ---------- Jenkins first-login password ----------
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
