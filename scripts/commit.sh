#!/usr/bin/env bash
# Actuator: the one way to commit. Runs the sensor, records the decision, pushes.
#   1) preflight (attribution/secret/integrity) — abort on failure
#   2) append a one-line entry to this machine's history.md (decision log / state)
#   3) commit + push
# Usage: bash scripts/commit.sh "what changed and why"
set -euo pipefail
source "$(dirname "$0")/lib.sh"

msg="${1:?usage: commit.sh \"message\"}"

git -C "$REPO_DIR" add -A

# 1) sensor gate (also runs via the pre-commit hook, but fail fast here too)
bash "$REPO_DIR/scripts/preflight.sh"

# 2) state: record the decision
hist="$REPO_DIR/machines/$(machine)/history.md"
if [ -f "$hist" ]; then
  printf -- '- %s: %s\n' "$(date +%F)" "$msg" >> "$hist"
  git -C "$REPO_DIR" add "$hist"
fi

# 3) commit + push
git -C "$REPO_DIR" commit -m "$msg"
if git -C "$REPO_DIR" remote | grep -q .; then
  git -C "$REPO_DIR" push
else
  echo "(no git remote configured — push skipped)"
fi
