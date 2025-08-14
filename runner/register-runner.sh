#!/usr/bin/env bash
# Usage: sudo bash register-runner.sh <GITLAB_URL> <REGISTRATION_TOKEN>
# Example: sudo bash register-runner.sh https://gitlab.com/ abcd1234

set -euo pipefail
GITLAB_URL="${1:-https://gitlab.com/}"
TOKEN="${2:-}"

if [ -z "$TOKEN" ]; then
  echo "Usage: sudo $0 <gitlab_url> <registration_token>"
  exit 2
fi

# Download and install gitlab-runner (Debian/Ubuntu)
curl -L --output /tmp/gitlab-runner.deb "https://gitlab-runner-downloads.s3.amazonaws.com/latest/deb/gitlab-runner_amd64.deb"
sudo dpkg -i /tmp/gitlab-runner.deb

# Register the runner (shell executor).
sudo gitlab-runner register --non-interactive \
  --url "$GITLAB_URL" \
  --registration-token "$TOKEN" \
  --name "deploy-vm-runner" \
  --tag-list "deploy-vm" \
  --executor "shell" \
  --run-untagged="false" \
  --locked="true"

echo "Runner registered. Add gitlab-runner to docker group so it can run docker commands:"
echo "  sudo usermod -aG docker gitlab-runner"
echo "Create a 'deploy' group and grant permissions to /home/deployer/app so the runner can copy files:"
echo "  sudo groupadd deploy || true"
echo "  sudo usermod -aG deploy deployer || true"
echo "  sudo usermod -aG deploy gitlab-runner || true"
echo "  sudo mkdir -p /home/deployer/app"
echo "  sudo chown -R deployer:deploy /home/deployer/app"
echo "  sudo chmod -R 2775 /home/deployer/app"
