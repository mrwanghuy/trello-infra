#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# TrelloLite - DEV auto-poll script
#
# WHAT IT DOES
#   For each repo (backend, frontend), checks GitHub for the highest rc tag.
#   If that tag is newer than the currently-deployed tag, runs dev.sh to
#   deploy it. Designed for cron (e.g. every 2 min).
#
# CRON SETUP (on the VPS, as the deploy user)
#   crontab -e
#   */2 * * * * /home/deploy/apps/trello-infra/deploy/poll-rc.sh >> /home/deploy/deploy/poll.log 2>&1
# ---------------------------------------------------------------------------

set -euo pipefail

LOG_PREFIX="[$(date -u +%Y-%m-%dT%H:%M:%SZ)]"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DEV_SH="$SCRIPT_DIR/dev.sh"

[[ -x "$DEV_SH" ]] || { echo "$LOG_PREFIX ERROR: $DEV_SH not executable"; exit 1; }

# Latest semver-sorted rc tag on a given remote git repo
latest_rc() {
  local repo_dir="$1"
  git -C "$repo_dir" ls-remote --tags --refs origin 'v*-rc*' \
    | awk '{print $2}' \
    | sed 's|refs/tags/||' \
    | sort -V \
    | tail -1
}

current_tag() {
  local repo_dir="$1"
  git -C "$repo_dir" describe --tags --exact-match 2>/dev/null || echo ""
}

for REPO in trello-backend trello-frontend; do
  DIR="$HOME/apps/$REPO"
  [[ -d "$DIR/.git" ]] || { echo "$LOG_PREFIX SKIP $REPO (not a git repo at $DIR)"; continue; }

  LATEST=$(latest_rc "$DIR")
  CURRENT=$(current_tag "$DIR")

  if [[ -z "$LATEST" ]]; then
    echo "$LOG_PREFIX $REPO: no rc tags upstream"
    continue
  fi

  if [[ "$LATEST" == "$CURRENT" ]]; then
    echo "$LOG_PREFIX $REPO: up to date ($CURRENT)"
    continue
  fi

  echo "$LOG_PREFIX $REPO: new rc tag $LATEST (current: ${CURRENT:-none}) -> deploying"
  if "$DEV_SH" "$REPO" "$LATEST"; then
    echo "$LOG_PREFIX $REPO: deploy OK"
  else
    echo "$LOG_PREFIX $REPO: deploy FAILED for $LATEST"
  fi
done
