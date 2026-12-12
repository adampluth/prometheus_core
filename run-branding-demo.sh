#!/bin/bash
# Run Adam's branding demo: every open branding PR (PPLT-588, 614, 618, 620,
# 622, 643, 644, 645) in one build, while the PRs wait to merge.
#
# Run it from anywhere inside your prometheus_core clone:
#   bash run-branding-demo.sh
#
# It doesn't touch your branches or your working tree. It fetches the demo
# branch from Adam's fork into a separate folder next to your clone
# (../prometheus_branding_demo), installs its packages there, and starts the
# frontend at http://localhost:5160 against your backend on localhost:8600.
# Start the platform first if it isn't running (in platform/: make up).
# Run it again to pick up Adam's latest. Delete the folder when you're done:
#   git worktree remove --force ../prometheus_branding_demo
set -euo pipefail

FORK=https://github.com/adampluth/prometheus_core.git
BRANCH=demo/branding-tip
PORT=5160

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Run this from inside your prometheus_core clone."; exit 1; }
DEMO="$(dirname "$ROOT")/prometheus_branding_demo"

echo "Fetching Adam's demo branch..."
git -C "$ROOT" fetch -q "$FORK" "$BRANCH"
if [ -d "$DEMO" ]; then
  git -C "$DEMO" checkout -q --detach FETCH_HEAD 2>/dev/null \
    || git -C "$DEMO" checkout -q --detach "$(git -C "$ROOT" rev-parse FETCH_HEAD)"
else
  git -C "$ROOT" worktree add -q --detach "$DEMO" FETCH_HEAD
fi
echo "Demo at: $(git -C "$DEMO" log --oneline -1)"

cd "$DEMO/platform/frontend"
echo "Installing packages (first run takes a minute)..."
npm ci --silent --no-audit --no-fund

if ! curl -s -o /dev/null --max-time 3 http://localhost:8600/; then
  echo
  echo "Nothing answers on localhost:8600, so the app can't sign in."
  echo "Start the platform first: cd $ROOT/platform && make up"
  exit 1
fi

if lsof -nP -iTCP:$PORT -sTCP:LISTEN >/dev/null 2>&1; then
  echo
  echo "Port $PORT is already in use, probably by an earlier run of this demo."
  echo "Stop that one (Ctrl+C in its terminal), or just open http://localhost:$PORT"
  exit 1
fi

echo
echo "Open http://localhost:$PORT  (Ctrl+C to stop)"
echo "Branding is under Project settings and Org settings > Branding & customization."
exec npx vite --port "$PORT" --strictPort
