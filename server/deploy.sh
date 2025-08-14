#!/usr/bin/env bash
set -euo pipefail
# deploy.sh - idempotent deploy script used by GitLab deploy job (and for manual runs on the VM)
# Expects a .env file with IMAGE=<registry>/<image>:<tag> (CI writes it before calling this script)

WORKDIR="/home/deployer/app"
cd "$WORKDIR"

# Load IMAGE from environment or .env
if [ -z "${IMAGE:-}" ]; then
  if [ -f .env ]; then
    # shellcheck disable=SC1091
    source .env
  fi
fi

if [ -z "${IMAGE:-}" ]; then
  echo "ERROR: IMAGE is not set. Provide IMAGE=registry/image:tag in .env or pass it via env."
  exit 2
fi

echo "Deploying image: $IMAGE"
# Save previous value for rollback
PREV_IMAGE=$(cat last_deployed_image.txt 2>/dev/null || echo "")

echo "Pulling $IMAGE"
docker pull "$IMAGE"

echo "Writing .env for docker-compose"
echo "IMAGE=$IMAGE" > .env

echo "Bringing up stack (docker compose)"
docker compose pull || true
docker compose up -d

echo "Waiting for healthcheck..."
for i in $(seq 1 12); do
  if curl -fsS --max-time 5 "http://localhost/${HEALTH_PATH:-health}" >/dev/null 2>&1; then
    echo "Health OK"
    echo "$IMAGE" > last_deployed_image.txt
    exit 0
  fi
  sleep 5
done

echo "Healthcheck failed. Attempting rollback..."
if [ -n "$PREV_IMAGE" ]; then
  echo "Rolling back to $PREV_IMAGE"
  echo "IMAGE=$PREV_IMAGE" > .env
  docker compose pull || true
  docker compose up -d
  echo "Rolled back to $PREV_IMAGE"
else
  echo "No previous image recorded. Manual intervention needed."
fi

exit 1
