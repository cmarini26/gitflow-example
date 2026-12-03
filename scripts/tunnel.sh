#!/usr/bin/env bash
# Share an environment on the internet with ngrok.
#
#   ./scripts/tunnel.sh production     # one public URL for production (port 8083)
#   ./scripts/tunnel.sh staging        # one public URL for staging    (port 8082)
#   ./scripts/tunnel.sh all            # staging + production at once (uses ngrok.yml)
#
# One-time setup: create a free ngrok account, then `ngrok config add-authtoken <token>`.
set -euo pipefail
cd "$(dirname "$0")/.."

case "${1:-production}" in
  dev)        exec ngrok http 8081 ;;
  staging)    exec ngrok http 8082 ;;
  production) exec ngrok http 8083 ;;
  all)
    [ -f ngrok.yml ] || cp ngrok.yml.example ngrok.yml
    # Merge your default config (authtoken) with this project's tunnel definitions.
    DEFAULT_CFG="$(ngrok config check 2>/dev/null | sed -n 's/^Valid configuration file at //p')"
    exec ngrok start --all --config "$DEFAULT_CFG" --config ngrok.yml ;;
  *) echo "usage: $0 <dev|staging|production|all>" >&2; exit 1 ;;
esac
