#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# TrelloLite - DEV deploy script
#
# WHERE THIS LIVES:
#   This script lives ON the VPS DEV (alias: my-vps-dev, user: deploy) at:
#     ~/deploy/dev.sh
#   Do NOT run it from your local machine. SSH into the VPS first.
#
# WHAT IT DOES:
#   Pulls a release-candidate tag (vX.Y.Z-rc) into the target repo under
#   ~/apps/<repo>, installs deps, runs migrations (backend) or builds
#   (frontend), then restarts the pm2 process.
#
# TAG CONVENTION:
#   On DEV we deploy the rc candidate (e.g. v0.1.0-rc). Only after smoke
#   test on DEV passes do we cut the stable tag (v0.1.0) and deploy to PROD.
# ---------------------------------------------------------------------------

set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 <repo> <tag>

  repo : trello-backend | trello-frontend
  tag  : release-candidate tag, e.g. v0.1.0-rc

Example:
  $0 trello-backend v0.1.0-rc
EOF
  exit 1
}

if [[ $# -lt 2 ]]; then
  usage
fi

REPO="$1"
TAG="$2"

case "$REPO" in
  trello-backend|trello-frontend) ;;
  *)
    echo "ERROR: unknown repo '$REPO' (expected trello-backend or trello-frontend)"
    usage
    ;;
esac

APP_DIR="$HOME/apps/$REPO"
if [[ ! -d "$APP_DIR" ]]; then
  echo "ERROR: $APP_DIR does not exist. Clone the repo there first."
  exit 1
fi

cd "$APP_DIR"

echo "==> Fetching tags"
git fetch --tags

echo "==> Checking out $TAG"
git checkout "$TAG"

echo "==> Installing dependencies"
npm ci --omit=dev || npm ci

if [[ "$REPO" == "trello-backend" ]]; then
  echo "==> Running prisma migrate deploy"
  npx prisma migrate deploy
else
  echo "==> Building frontend"
  npm run build
fi

echo "==> Restarting pm2 process: $REPO"
pm2 restart "$REPO" || pm2 start ecosystem.config.js --only "$REPO"

echo ""
echo "OK: $REPO deployed to DEV at tag $TAG ($(date -u +%Y-%m-%dT%H:%M:%SZ))"
