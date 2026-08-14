#!/usr/bin/env bash
# Computational sensor, run at commit time. Blocks:
#   0) a staged .env / secret file
#   1) AI-attribution traces in the staged diff
#   2) integrity failures (delegates to verify.sh)
# Any failure => nonzero exit => commit blocked. Success is silent-ish; failures
# are loud (that asymmetry is the point).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# 0) staged secret files
staged_env="$(git -C "$REPO_DIR" diff --cached --name-only | grep -E '(^|/)\.env($|\.)' || true)"
if [ -n "$staged_env" ]; then
  echo "preflight: a .env file is staged — secrets do not go in the repo:" >&2
  printf '   %s\n' $staged_env >&2
  echo "   unstage it: git reset <file>" >&2
  exit 1
fi

# 1) attribution traces in ADDED lines only (context lines are fine).
#    Skip the harness meta-files that legitimately describe the pattern: the docs
#    that teach the rule, this guard's shared lib, and the message hook. Everything
#    else (i.e. your actual code and content) is scanned.
meta='^(README\.md|AGENTS\.md|HARNESS\.md|scripts/lib\.sh|scripts/preflight\.sh|\.githooks/commit-msg)$'
scan_files="$(git -C "$REPO_DIR" diff --cached --name-only | grep -vE "$meta" || true)"
if [ -n "$scan_files" ]; then
  added="$(git -C "$REPO_DIR" diff --cached --unified=0 -- $scan_files | grep '^+' | grep -v '^+++' || true)"
  if [ -n "$added" ] && printf '%s' "$added" | grep -qiE "$(attribution_pattern)"; then
    echo "preflight: AI-attribution trace in staged diff (see AGENTS.md → Rules)." >&2
    exit 1
  fi
fi

# 2) integrity
bash "$REPO_DIR/scripts/verify.sh" >/dev/null || {
  echo "preflight: verify.sh failed — run 'bash scripts/verify.sh' to see why." >&2
  exit 1
}

exit 0
