# GitLab CI/CD -> Self-hosted VM Runner (Docker) — Complete Package

This archive contains the files and scripts to set up a secure GitLab CI/CD pipeline that:
- builds a Docker image,
- pushes it to your container registry,
- and deploys it on a self-hosted VM runner (shell executor) using Docker Compose,
- with healthchecks and automatic rollback on failure.

## Archive contents
- `.gitlab-ci.yml` — CI pipeline (root of repo)
- `server/docker-compose.yml` — example compose file used on the VM
- `server/deploy.sh` — idempotent deployment script (used by CI & for manual deploys)
- `server/.env.example` — example environment file for the deployment directory
- `runner/register-runner.sh` — helper script to install & register a GitLab Runner on the VM
- `runner/config.toml.example` — sample runner config
- `README.md` (this file)

---
## Step-by-step guide

### 1) Prepare your GitLab repository
Put `.gitlab-ci.yml` in the root of your repository and push to GitLab. This file contains build, test and deploy stages.

### 2) Create required CI/CD variables in GitLab (Project → Settings → CI/CD → Variables)
Create the following variables (mark **Protected** for production):
- `REGISTRY` - URL of your registry, e.g. registry.example.com or registry.gitlab.com
- `REGISTRY_USER` - username to push images
- `REGISTRY_PASSWORD` - password/token (set **Protected** and **Masked**)
- `IMAGE_NAME` - fully qualified image path without tag, e.g. registry.example.com/mygroup/myproject
Optional:
- `DEPLOY_HOST` - host used for environment URL shown in GitLab (not used by shell-executor)
Notes:
- Mark `REGISTRY_PASSWORD` as **Protected** and **Masked**. Mark `IMAGE_NAME` and `REGISTRY` as Protected if you require extra restrictions.
- If you use GitLab Container Registry, you can use `CI_REGISTRY`/`CI_REGISTRY_IMAGE`/`CI_REGISTRY_USER`/`CI_REGISTRY_PASSWORD` instead of custom variables.

### 3) Prepare the VM (Ubuntu/Debian example)
Replace `<your-user>` and run the commands on the target VM where you will register the self-hosted runner.

#### Install Docker & docker-compose plugin
```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg lsb-release
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo       "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable"       | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
sudo systemctl enable --now docker
```

#### Create deploy user & directory
```bash
sudo adduser --gecos "" --disabled-password deployer
sudo groupadd deploy || true
sudo usermod -aG deploy deployer || true
sudo mkdir -p /home/deployer/app
sudo chown -R deployer:deploy /home/deployer/app
sudo chmod -R 2775 /home/deployer/app
```

### 4) Install & register GitLab Runner (on the VM)
On the VM run (replace `<GITLAB_URL>` and `<REGISTRATION_TOKEN>`):
```bash
sudo bash runner/register-runner.sh "<GITLAB_URL>" "<REGISTRATION_TOKEN>"
```
After the script completes, add the runner user to docker & deploy groups so it can manage containers and write to the deploy directory:
```bash
sudo usermod -aG docker gitlab-runner
sudo usermod -aG deploy gitlab-runner || true
sudo systemctl restart gitlab-runner
```

**Important**: The runner must be registered with the tag `deploy-vm` (the provided script does this). The `.gitlab-ci.yml` deploy job uses that tag so only this runner will pick it up.

### 5) Place server files on the VM (optional — CI can copy repo files)
If you prefer to prepare the deploy folder manually, copy `server/docker-compose.yml` and `server/deploy.sh` to `/home/deployer/app/` and set ownership/permissions:
```bash
sudo cp server/docker-compose.yml /home/deployer/app/docker-compose.yml
sudo cp server/deploy.sh /home/deployer/app/deploy.sh
sudo chown deployer:deploy /home/deployer/app/docker-compose.yml /home/deployer/app/deploy.sh
sudo chmod +x /home/deployer/app/deploy.sh
```

### 6) Trigger pipeline & deploy
1. Commit & push your repository to GitLab (ensure `.gitlab-ci.yml` is present).
2. Pipeline will run `build` stage and push images to your registry.
3. When build completes, go to the pipeline page in GitLab and run the `deploy` job manually for the `main` branch (the job is `when: manual` for safety). The `deploy` job will run on the self-hosted runner and perform `docker compose pull` + `docker compose up -d` in `/home/deployer/app`.

### 7) Troubleshooting tips
- If the runner fails to run Docker commands, ensure `gitlab-runner` user is in the `docker` group:
  ```bash
  sudo usermod -aG docker gitlab-runner
  sudo systemctl restart gitlab-runner
  ```
- If CI fails to copy files to `/home/deployer/app` check permissions and group membership.
- Inspect runner logs: `sudo journalctl -u gitlab-runner -f`
- Inspect Docker logs and container status: `docker ps`, `docker logs <container>`
- If healthcheck fails, check application logs and ensure the container exposes `/health` or adjust `HEALTH_PATH` in `deploy.sh`.

### 8) Security best practices (summary)
- Use **Protected** branches and mark the `deploy` job as `when: manual` for production.
- Protect & mask registry credentials in GitLab CI variables.
- Lock the runner to your project or group (during registration or in GitLab UI).
- Rotate registry credentials and runner tokens regularly.
- Consider using ephemeral deploy keys or a secrets manager for advanced setups.

---
If you want, I can:
- Adapt the pipeline to use **SSH-based deploy** (runner on a different machine), or
- Make the `deploy` job fully automatic (remove `when: manual`), or
- Add a multi-service compose example (frontend + backend + nginx) and update healthchecks accordingly.

