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

# Tool config paths that receive AGENTS.md as a symlink. Auto-discovered: a tool is
# included only when its config dir (or CLI) is actually present on this machine, so
# you don't have to hand-edit a list per host. Extend it two ways:
#   • add a probe line below for a tool not covered here, or
#   • export HARNESS_TOOL_LINKS with extra absolute paths (space/newline separated).
bootstrap_links() {
  local n=0
  add() { printf '%s\n' "$1"; n=$((n + 1)); }
  [ -d "$HOME/.claude" ]          && add "$HOME/.claude/CLAUDE.md"
  [ -d "$HOME/.codex" ]           && add "$HOME/.codex/AGENTS.md"
  [ -d "$HOME/.config/opencode" ] && add "$HOME/.config/opencode/AGENTS.md"
  [ -d "$HOME/.cursor" ]          && add "$HOME/.cursor/AGENTS.md"
  [ -d "$HOME/.gemini" ]          && add "$HOME/.gemini/AGENTS.md"
  { [ -d "$HOME/.aider" ] || command -v aider >/dev/null 2>&1; } && add "$HOME/.aider.conf.md"
  # User-supplied extras (always honored).
  if [ -n "${HARNESS_TOOL_LINKS:-}" ]; then
    local p; for p in $HARNESS_TOOL_LINKS; do add "$p"; done
  fi
  # Never link nothing silently: if no tool was detected, fall back to the Claude path
  # so setup.sh still wires up the most common case (and prints it).
  [ "$n" -eq 0 ] && add "$HOME/.claude/CLAUDE.md"
}

# Secret-shaped strings (single source of truth for preflight.sh + audit.sh). Format
# match only, across the common providers. These are regexes, not real keys, so this
# file never matches itself. Add formats as you adopt new services.
secret_pattern() {
  printf '%s' 'sk-[A-Za-z0-9]{32,}|sk-ant-[A-Za-z0-9]{30,}|sk_live_[0-9A-Za-z]{16,}|gh[opsu]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{82}|glpat-[0-9A-Za-z_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|xox[baprs]-[0-9A-Za-z-]{10,}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{6,}|://[^/:@[:space:]]+:[^/:@[:space:]]+@|-----BEGIN [A-Z ]*PRIVATE KEY-----'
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
