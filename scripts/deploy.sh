#!/usr/bin/env bash
# Deploy a branch (or tag) from GitHub into a local "server" directory and (re)start it.
#
#   ./scripts/deploy.sh dev                     # deploys origin/develop  -> http://localhost:8081
#   ./scripts/deploy.sh staging                 # deploys origin/staging  -> http://localhost:8082
#   ./scripts/deploy.sh production              # deploys origin/main     -> http://localhost:8083
#   ./scripts/deploy.sh production v1.0.0       # deploy a specific tag/commit (rollback)
#
# Note: it deploys what is on GitHub, not your working copy. Unpushed work never ships.
# Works on macOS/Linux and on Windows in Git Bash or WSL.
set -euo pipefail

ENV_NAME="${1:-}"
case "$ENV_NAME" in
  dev)        BRANCH=develop; PORT=8081 ;;
  staging)    BRANCH=staging; PORT=8082 ;;
  production) BRANCH=main;    PORT=8083 ;;
  *) echo "usage: $0 <dev|staging|production> [ref]" >&2; exit 1 ;;
esac
REF="${2:-$BRANCH}"

REPO_URL="${REPO_URL:-https://github.com/cmarini26/gitflow-example.git}"
BASE="${GITFLOW_ENVS:-$HOME/gitflow-envs}"
MIRROR="$BASE/.mirror.git"
ENV_DIR="$BASE/$ENV_NAME"
STAMP="$(date +%Y%m%d-%H%M%S)"
RELEASE_DIR="$ENV_DIR/releases/$STAMP"

command -v php >/dev/null || { echo "php is required on this machine to serve $ENV_NAME" >&2; exit 1; }

# 1. Get the latest code from GitHub (a bare mirror, so we never touch a working copy).
if [ ! -d "$MIRROR" ]; then
  echo "→ cloning $REPO_URL"
  mkdir -p "$BASE"
  git clone --quiet --mirror "$REPO_URL" "$MIRROR"
else
  echo "→ fetching latest from GitHub"
  git --git-dir="$MIRROR" remote update --prune >/dev/null
fi

COMMIT="$(git --git-dir="$MIRROR" rev-parse --verify --quiet "$REF^{commit}")" \
  || { echo "ref '$REF' not found on GitHub (did you push it?)" >&2; exit 1; }

# 2. Export that exact commit into a fresh, timestamped release directory.
echo "→ building release $STAMP from $REF @ ${COMMIT:0:7}"
mkdir -p "$RELEASE_DIR"
git --git-dir="$MIRROR" archive "$COMMIT" | tar -x -C "$RELEASE_DIR"
cat > "$RELEASE_DIR/release.json" <<JSON
{"env": "$ENV_NAME", "branch": "$REF", "commit": "$COMMIT", "deployed_at": "$(date '+%Y-%m-%d %H:%M:%S')"}
JSON

# 3. Stop the old server, start the new one, record which release is live.
if [ -f "$ENV_DIR/server.pid" ]; then
  kill "$(cat "$ENV_DIR/server.pid")" 2>/dev/null || true
  rm -f "$ENV_DIR/server.pid"
  sleep 0.5
fi
APP_ENV="$ENV_NAME" nohup php -S "127.0.0.1:$PORT" -t "$RELEASE_DIR/public" \
  >"$ENV_DIR/server.log" 2>&1 &
echo $! > "$ENV_DIR/server.pid"
echo "$STAMP" > "$ENV_DIR/CURRENT"

# 4. Keep the last 5 releases so rollbacks stay possible, delete older ones.
ls -1 "$ENV_DIR/releases" | sort -r | tail -n +6 | while read -r old; do
  rm -rf "$ENV_DIR/releases/$old"
done

sleep 0.5
echo "✓ $ENV_NAME is live at http://localhost:$PORT  ($REF @ ${COMMIT:0:7})"
