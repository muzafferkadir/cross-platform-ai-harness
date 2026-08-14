#!/usr/bin/env bash
# Shared harness helpers. Sourced by every script. No side effects on source.

# Force UTF-8 stdout so non-ASCII in .md/commit messages never crashes Python on
# Windows (cp1252 default). No-op on macOS/Linux.
export PYTHONUTF8=1

# Absolute path to the repo root (this file lives in scripts/).
repo_dir() { cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd; }
REPO_DIR="${REPO_DIR:-$(repo_dir)}"

# The one guide that gets injected into every AI tool.
BOOTSTRAP="$REPO_DIR/AGENTS.md"

# Current machine: lowercased short hostname, spaces to dashes.
machine() {
  local m
  m=$(hostname -s 2>/dev/null || hostname 2>/dev/null || echo unknown)
  printf '%s\n' "$m" | tr '[:upper:]' '[:lower:]' | sed 's/ /-/g'
}

# First working Python. On Windows `python3` is often a Store stub that prints a
# message and exits nonzero; the real one is `python`. Whichever runs wins.
py() {
  local p
  for p in python3 python; do
    if command -v "$p" >/dev/null 2>&1 && "$p" -c 'import sys' >/dev/null 2>&1; then
      printf '%s\n' "$p"; return 0
    fi
  done
  printf 'python3\n'; return 1
}

# Tool config paths that receive AGENTS.md as a symlink. Edit for your own tools.
bootstrap_links() {
  printf '%s\n' \
    "$HOME/.claude/CLAUDE.md" \
    "$HOME/.codex/AGENTS.md" \
    "$HOME/.config/opencode/AGENTS.md"
}

# AI-attribution pattern (single source of truth). Built from parts so this file
# does not match its own scan. If you change it, update .githooks/commit-msg too
# (that hook keeps its own copy on purpose — see the comment there).
attribution_pattern() {
  # Every trigger is built from concatenated parts (and the emoji at runtime) so this
  # file — and anything that greps for the pattern — never matches itself.
  local ca="Co-Authored""-By"
  local gw="Generated"" with"
  local gb="generated"" by"
  local ab="Assisted"" by AI"
  local au="@author"" (claude|ai|gpt|gemini)"
  local robot; robot="$(printf '\xf0\x9f\xa4\x96')"   # 🤖
  printf '%s' "${ca}|${gw}|${gb}|${ab}|${robot}|${au}"
}
