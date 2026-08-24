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

# 0b) secret-shaped strings in ADDED lines (deterministic gate — the format scan that
#     audit.sh does periodically, applied here at commit time so a stray key can't be
#     committed or pushed). Placeholder/example lines are ignored.
added_all="$(git -C "$REPO_DIR" diff --cached --unified=0 | grep '^+' | grep -v '^+++' || true)"
if [ -n "$added_all" ]; then
  # Extract the MATCHED token first, then drop placeholder-looking ones. Filtering by
  # match (not by line) closes the "real key + '# example' on the same line" bypass.
  staged_secret="$(printf '%s\n' "$added_all" | grep -oE "$(secret_pattern)" \
    | grep -viE 'example|placeholder|dummy|redacted|changeme|your[-_]?(key|token|secret)|x{4,}' | head -1 || true)"
  if [ -n "$staged_secret" ]; then
    echo "preflight: a secret-shaped string is staged — secrets do not go in the repo:" >&2
    echo "   matched: ${staged_secret:0:12}… (use a secrets manager; keep only placeholders)" >&2
    exit 1
  fi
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
