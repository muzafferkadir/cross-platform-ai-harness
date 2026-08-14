#!/usr/bin/env bash
# Actuator: install the harness on THIS machine. Idempotent.
#   1) make scripts + hooks executable
#   2) register LOCAL git hooks (this repo only)
#   3) create this machine's leaf from the template if missing
#   4) symlink AGENTS.md into each AI tool + self-heal (delegates to check.sh)
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/scripts/lib.sh"

echo "== setup =="

echo "[1/4] permissions"
chmod +x "$DIR"/scripts/*.sh "$DIR"/.githooks/* "$DIR/setup.sh" 2>/dev/null || true

echo "[2/4] local git hooks"
if git -C "$DIR" rev-parse --git-dir >/dev/null 2>&1; then
  # --local: guard ONLY this repo. A global core.hooksPath would run these hooks in
  # every repo you own — powerful, but then each hook must early-exit elsewhere.
  git -C "$DIR" config --local core.hooksPath .githooks
  echo "  [ok] core.hooksPath -> .githooks (local)"
else
  echo "  [skip] not a git repo yet — run 'git init' then rerun setup.sh"
fi

echo "[3/4] machine leaf"
leaf="$DIR/machines/$(machine)"
if [ ! -d "$leaf" ]; then
  cp -R "$DIR/machines/_template" "$leaf"
  echo "  [ok] created machines/$(machine)/"
else
  echo "  [ok] machines/$(machine)/ exists"
fi

echo "[4/4] tool symlinks + self-heal"
bash "$DIR/scripts/check.sh"

echo "setup done."
