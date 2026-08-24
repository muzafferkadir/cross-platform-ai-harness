#!/usr/bin/env bash
# Actuator: the one way to commit. Runs the sensor, records the decision, commits.
#   1) preflight (attribution/secret/integrity) — abort on failure
#   2) append a one-line entry to this machine's history.md (decision log / state)
#   3) commit — and push ONLY when asked (this repo holds real inventory; pushing is
#      outward-facing, so it's opt-in, not automatic)
# Usage: bash scripts/commit.sh "what changed and why" [--push]
#        HARNESS_PUSH=1 bash scripts/commit.sh "…"   # same as --push
set -euo pipefail
source "$(dirname "$0")/lib.sh"

msg=""; DO_PUSH="${HARNESS_PUSH:-0}"
for a in "$@"; do
  case "$a" in --push) DO_PUSH=1 ;; *) [ -z "$msg" ] && msg="$a" ;; esac
done
[ -n "$msg" ] || { echo "usage: commit.sh \"message\" [--push]" >&2; exit 2; }

git -C "$REPO_DIR" add -A

# 1) sensor gate (also runs via the pre-commit hook, but fail fast here too)
bash "$REPO_DIR/scripts/preflight.sh"

# 2) state: record the decision
hist="$REPO_DIR/machines/$(machine)/history.md"
if [ -f "$hist" ]; then
  printf -- '- %s: %s\n' "$(date +%F)" "$msg" >> "$hist"
  git -C "$REPO_DIR" add "$hist"
fi

# 3) commit (local), then push only when explicitly asked
git -C "$REPO_DIR" commit -m "$msg"
if [ "$DO_PUSH" != 1 ]; then
  echo "committed locally. push when you've confirmed the remote is private:"
  echo "  bash scripts/commit.sh \"…\" --push   (or: git -C \"$REPO_DIR\" push)"
elif git -C "$REPO_DIR" remote | grep -q .; then
  remote_url="$(git -C "$REPO_DIR" remote get-url origin 2>/dev/null || echo '?')"
  echo "pushing to: $remote_url"
  git -C "$REPO_DIR" push
else
  echo "--push requested but no git remote configured — nothing pushed"
fi
