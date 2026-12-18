#!/bin/bash
set -u

# ---------- System update + basics ----------
sudo dnf update -y
sudo dnf install -y unzip wget

# ---------- Git ----------
sudo dnf install -y git
git --version
# Optional: set your identity (uncomment and edit)
# git config --global user.name "Your Name"
# git config --global user.email "you@example.com"

# ---------- Java 21 (Jenkins needs 21 or 25) ----------
sudo dnf install -y java-21-amazon-corretto
sudo alternatives --set java "$(ls -d /usr/lib/jvm/java-21-amazon-corretto*/bin/java | head -1)"
sudo dnf remove -y java-17-amazon-corretto java-17-amazon-corretto-headless 2>/dev/null
java -version

# ---------- Docker ----------
sudo dnf install -y docker
sudo systemctl enable --now docker
id ec2-user &>/dev/null && sudo usermod -aG docker ec2-user

# ---------- AWS CLI v2 ----------
curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
unzip -q -o /tmp/awscliv2.zip -d /tmp
sudo /tmp/aws/install --update

# ---------- Jenkins ----------
sudo wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/rpm-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/rpm-stable/jenkins.io-2023.key
sudo dnf install -y jenkins
sudo usermod -aG docker jenkins
sudo systemctl daemon-reload
sudo systemctl reset-failed jenkins 2>/dev/null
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
grep -q '^vm.max_map_count' /etc/sysctl.conf || echo "vm.max_map_count=524288" | sudo tee -a /etc/sysctl.conf
grep -q '^fs.file-max' /etc/sysctl.conf || echo "fs.file-max=131072" | sudo tee -a /etc/sysctl.conf

# ---------- SonarQube (skipped if container exists) ----------
if ! sudo docker ps -a --format '{{.Names}}' | grep -qx sonarqube; then
  sudo docker run -d --name sonarqube \
    --restart unless-stopped \
    -p 9000:9000 \
    -v sonarqube_data:/opt/sonarqube/data \
    -v sonarqube_extensions:/opt/sonarqube/extensions \
    -v sonarqube_logs:/opt/sonarqube/logs \
    sonarqube:community
fi

# ---------- Nexus, latest (skipped if container exists) ----------
if ! sudo docker ps -a --format '{{.Names}}' | grep -qx nexus; then
  sudo docker run -d --name nexus \
    --restart unless-stopped \
    -p 8081:8081 \
    -v nexus_data:/nexus-data \
    sonatype/nexus3:latest
fi

# ---------- Verify ----------
git --version
sudo docker --version
aws --version
java -version
trivy --version
sudo systemctl status jenkins --no-pager
sudo docker ps

# ---------- Jenkins password ----------
echo "Waiting for Jenkins to start..."
for i in $(seq 1 30); do
  [ -f /var/lib/jenkins/secrets/initialAdminPassword ] && break
  sleep 5
done
echo "Jenkins admin password:"
sudo cat /var/lib/jenkins/secrets/initialAdminPassword

# ---------- Nexus password ----------
echo "Waiting for Nexus to start (2-3 min)..."
for i in $(seq 1 40); do
  sudo docker exec nexus test -f /nexus-data/admin.password 2>/dev/null && break
  sleep 5
done
echo "Nexus admin password:"
sudo docker exec nexus cat /nexus-data/admin.password; echo
