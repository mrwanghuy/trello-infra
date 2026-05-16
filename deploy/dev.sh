#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# TrelloLite - DEV deploy script (runs ON the VPS DEV, user: deploy)
#
# WHAT IT DOES
#   For one repo (backend or frontend), fetches the given rc tag, installs,
#   builds, runs DB sync (backend only), restarts pm2 process.
#
# WHERE IT LIVES
#   Canonical copy is in the trello-infra repo. On the VPS it is reachable as
#     ~/apps/trello-infra/deploy/dev.sh
#   You may symlink it to ~/deploy/dev.sh for convenience.
#
# USAGE
#   dev.sh <repo> <tag>
#     repo : trello-backend | trello-frontend
#     tag  : a release-candidate tag like v0.1.0-rc.2  (must end with -rc*)
#
# DB NOTE
#   We currently use `prisma db push` because there are no migration files
#   yet. When migrations land, swap to `prisma migrate deploy`.
# ---------------------------------------------------------------------------

set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 <repo> <tag>
  repo : trello-backend | trello-frontend
  tag  : release-candidate, e.g. v0.1.0-rc.2 (must contain -rc)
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

if [[ "$TAG" != *-rc* ]]; then
  echo "ERROR: dev.sh only accepts rc tags (got '$TAG'). Use prod.sh for stable tags."
  exit 1
fi

APP_DIR="$HOME/apps/$REPO"
[[ -d "$APP_DIR" ]] || { echo "ERROR: $APP_DIR not found. Clone the repo first."; exit 1; }

cd "$APP_DIR"

echo "==> [$(date -u +%H:%M:%SZ)] Fetching tags for $REPO"
git fetch --tags --prune --force

echo "==> Checking out $TAG"
git checkout --detach "$TAG"

echo "==> Installing deps (full, includes devDeps)"
npm ci --no-audit --no-fund

if [[ "$REPO" == "trello-backend" ]]; then
  echo "==> prisma generate"
  npx prisma generate
  echo "==> prisma db push (no migration files yet)"
  npx prisma db push --accept-data-loss
  echo "==> Clean build"
  rm -rf dist tsconfig.tsbuildinfo
  npm run build
  test -f dist/main.js || { echo "ERROR: dist/main.js missing after build"; exit 1; }
  echo "==> pm2 restart/start trello-backend"
  if pm2 describe trello-backend > /dev/null 2>&1; then
    pm2 restart trello-backend --update-env
  else
    pm2 start dist/main.js --name trello-backend --time
  fi
else
  echo "==> next build"
  npm run build
  echo "==> pm2 restart/start trello-frontend"
  if pm2 describe trello-frontend > /dev/null 2>&1; then
    pm2 restart trello-frontend --update-env
  else
    pm2 start npm --name trello-frontend --time -- start
  fi
fi

pm2 save > /dev/null

echo ""
echo "OK: $REPO -> $TAG deployed to DEV at $(date -u +%Y-%m-%dT%H:%M:%SZ)"
