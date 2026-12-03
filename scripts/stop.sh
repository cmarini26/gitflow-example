#!/usr/bin/env bash
# Stop deployed environment servers.   ./scripts/stop.sh [dev|staging|production]   (default: all)
set -euo pipefail
BASE="${GITFLOW_ENVS:-$HOME/gitflow-envs}"
for env in ${1:-dev staging production}; do
  pidfile="$BASE/$env/server.pid"
  if [ -f "$pidfile" ]; then
    kill "$(cat "$pidfile")" 2>/dev/null || true
    rm -f "$pidfile"
    echo "✓ stopped $env"
  else
    echo "· $env not running"
  fi
done
