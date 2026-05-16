#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# TrelloLite - PROD deploy script
#
# WHERE THIS LIVES:
#   This script lives ON the VPS PROD (alias: my-vps-prod, user: deploy) at:
#     ~/deploy/prod.sh
#   Do NOT run it from your local machine. SSH into the VPS first.
#
# WHAT IT DOES:
#   Deploys a STABLE tag (vX.Y.Z, no -rc suffix) to PROD. Refuses any tag
#   that looks like an rc candidate. Requires explicit confirmation.
#
# TAG CONVENTION:
#   PROD only accepts stable tags. The same commit must already have been
#   tested on DEV with the matching -rc tag.
# ---------------------------------------------------------------------------

set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 <repo> <tag>

  repo : trello-backend | trello-frontend
  tag  : STABLE tag, e.g. v0.1.0 (NO -rc suffix)

Example:
  $0 trello-backend v0.1.0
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

if [[ "$TAG" == *-rc* ]]; then
  echo "ERROR: '$TAG' looks like a release-candidate tag."
  echo "       PROD only accepts stable tags (no -rc suffix)."
  exit 1
fi

cat <<'BANNER'
============================================================
  WARNING: PROD DEPLOY
============================================================
You are about to deploy to PRODUCTION.
Make sure the matching -rc tag has been tested on DEV.
BANNER

echo "  repo : $REPO"
echo "  tag  : $TAG"
echo "============================================================"

read -r -p "Type 'DEPLOY' to confirm: " confirm
[[ "$confirm" == "DEPLOY" ]] || { echo "Aborted."; exit 1; }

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
echo "OK: $REPO deployed to PROD at tag $TAG ($(date -u +%Y-%m-%dT%H:%M:%SZ))"
