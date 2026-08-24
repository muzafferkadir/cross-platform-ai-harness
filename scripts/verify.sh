#!/usr/bin/env bash
# Read-only integrity sensor: shell syntax + JSON parse + symlink targets.
# Returns nonzero on any hard failure so preflight can block the commit.
set -euo pipefail
source "$(dirname "$0")/lib.sh"
# py() returns nonzero if no interpreter was found; capture without letting set -e
# abort here — a missing Python must degrade to "skip JSON", never block the commit.
PYTHON="$(py 2>/dev/null || true)"
FAIL=0
pass() { echo "[ok] $*"; }
fail() { echo "[fail] $*"; FAIL=$((FAIL + 1)); }

# Tracked + untracked-but-not-ignored files of a given glob, repo-relative.
tracked() { git -C "$REPO_DIR" ls-files --cached --others --exclude-standard "$@" 2>/dev/null; }

echo "== verify =="

echo "[1/3] shell syntax"
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if bash -n "$REPO_DIR/$f" 2>/dev/null; then pass "syntax $f"; else fail "syntax $f"; fi
done < <(tracked '*.sh')

echo "[2/3] JSON parse"
if [ -n "$PYTHON" ] && command -v "$PYTHON" >/dev/null 2>&1; then
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    if "$PYTHON" -m json.tool "$REPO_DIR/$f" >/dev/null 2>&1; then pass "json $f"; else fail "json $f"; fi
  done < <(tracked '*.json')
else
  echo "[skip] no python interpreter — JSON parse skipped (not a failure)"
fi

echo "[3/3] bootstrap symlink targets"
while IFS= read -r t; do
  [ -n "$t" ] || continue
  if [ -L "$t" ] && [ "$t" -ef "$BOOTSTRAP" ]; then
    pass "link $t"
  else
    echo "[warn] $t not linked to AGENTS.md (run: bash scripts/check.sh)"
  fi
done < <(bootstrap_links)

echo ""
if [ "$FAIL" -eq 0 ]; then
  echo "RESULT: OK"
else
  echo "RESULT: FAIL=$FAIL"
  exit 1
fi
