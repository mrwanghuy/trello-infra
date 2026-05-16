#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# TrelloLite - PROD deploy script (runs ON the VPS PROD)
#
# Same shape as dev.sh but enforces STABLE tag (no -rc) and requires
# typing DEPLOY to confirm. Use only after the rc has been smoke-tested
# on DEV.
# ---------------------------------------------------------------------------

set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 <repo> <tag>
  repo : trello-backend | trello-frontend
  tag  : stable tag (NO -rc suffix), e.g. v0.1.0
EOF
  exit 1
}

[[ $# -ge 2 ]] || usage
REPO="$1"
TAG="$2"

case "$REPO" in
  trello-backend|trello-frontend) ;;
  *) echo "ERROR: unknown repo '$REPO'"; usage ;;
esac

if [[ "$TAG" == *-rc* ]]; then
  echo "ERROR: prod.sh rejects rc tags. Promote with: git tag $TAG && git push origin $TAG"
  exit 1
fi

cat <<BANNER

================================================================
  WARNING: about to deploy $REPO -> $TAG to PRODUCTION.
  This will restart the live process and apply any DB changes.
================================================================
BANNER

read -r -p "Type 'DEPLOY' to confirm: " confirm
[[ "$confirm" == "DEPLOY" ]] || { echo "Aborted."; exit 1; }

APP_DIR="$HOME/apps/$REPO"
[[ -d "$APP_DIR" ]] || { echo "ERROR: $APP_DIR not found."; exit 1; }

cd "$APP_DIR"

echo "==> Fetching tags"
git fetch --tags --prune --force

echo "==> Checking out $TAG"
git checkout --detach "$TAG"

echo "==> npm ci"
npm ci --no-audit --no-fund

if [[ "$REPO" == "trello-backend" ]]; then
  echo "==> prisma generate + migrate deploy"
  npx prisma generate
  npx prisma migrate deploy
  rm -rf dist tsconfig.tsbuildinfo
  npm run build
  if pm2 describe trello-backend > /dev/null 2>&1; then
    pm2 restart trello-backend --update-env
  else
    pm2 start dist/main.js --name trello-backend --time
  fi
else
  npm run build
  if pm2 describe trello-frontend > /dev/null 2>&1; then
    pm2 restart trello-frontend --update-env
  else
    pm2 start npm --name trello-frontend --time -- start
  fi
fi

pm2 save > /dev/null

echo ""
echo "OK: $REPO -> $TAG deployed to PROD at $(date -u +%Y-%m-%dT%H:%M:%SZ)"
