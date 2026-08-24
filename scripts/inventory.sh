#!/usr/bin/env bash
# Read-only: print this machine's tool inventory as evidence-backed markdown rows,
# ready to paste into machines/<host>/AGENTS.md. The point is to remove guessing from
# onboarding — a version lands in a leaf only because a real command printed it here.
#
#   bash scripts/inventory.sh            # default tool list
#   bash scripts/inventory.sh node docker rg   # only these
set -uo pipefail
source "$(dirname "$0")/lib.sh"

# What to probe: "label|command". Edit freely for your stack.
default_tools=(
  "node|node --version"
  "npm|npm --version"
  "python|python3 --version"
  "git|git --version"
  "docker|docker --version"
  "ripgrep|rg --version"
  "go|go version"
  "rustc|rustc --version"
)

# If args are given, keep only matching labels.
selected=()
if [ "$#" -gt 0 ]; then
  for t in "${default_tools[@]}"; do
    for want in "$@"; do
      case "${t%%|*}" in "$want") selected+=("$t") ;; esac
    done
  done
else
  selected=("${default_tools[@]}")
fi

echo "## inventory — $(machine) ($(uname -s))"
echo ""
echo "| What | Status | Evidence |"
echo "|---|---|---|"
for entry in "${selected[@]}"; do
  label="${entry%%|*}"; cmd="${entry#*|}"; bin="${cmd%% *}"
  if command -v "$bin" >/dev/null 2>&1; then
    # First line of output, first version-looking token if present.
    out="$(bash -c "$cmd" 2>&1 | head -1)"
    ver="$(printf '%s' "$out" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)"
    printf '| %s | `%s` | `%s` |\n' "$label" "${ver:-installed}" "$cmd"
  else
    printf '| %s | missing | `%s` |\n' "$label" "$cmd"
  fi
done
echo ""
echo "> Output of scripts/inventory.sh — paste the rows above, don't hand-edit versions."
