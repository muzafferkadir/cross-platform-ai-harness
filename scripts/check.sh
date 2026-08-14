#!/usr/bin/env bash
# Sensor + actuator: self-heal the harness. Measures drift, then repairs it.
# Idempotent — safe to run every session (it is step 3 of the bootstrap protocol).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

repaired=0
echo "== harness check =="
echo "repo: $REPO_DIR"
echo "machine: $(machine)"

echo "[1/2] tool symlinks -> AGENTS.md"
while IFS= read -r target; do
  [ -n "$target" ] || continue
  # -ef compares by device+inode, not string. On a case-insensitive filesystem
  # (macOS default) a repo reached as Dev/ or dev/ resolves to the SAME file, so a
  # string compare would "repair" a perfectly good link on every run. -ef stays
  # correct there AND still catches a wrong target on case-sensitive Linux.
  if [ -L "$target" ] && [ -e "$target" ] && [ "$target" -ef "$BOOTSTRAP" ]; then
    echo "  [ok] $target"
  elif [ -e "$target" ] && [ ! -L "$target" ]; then
    echo "  [skip] $target is a real file, not a symlink — leaving it alone"
  else
    mkdir -p "$(dirname "$target")"
    ln -sf "$BOOTSTRAP" "$target"
    echo "  [repaired] $target -> AGENTS.md"
    repaired=$((repaired + 1))
  fi
done < <(bootstrap_links)

echo "[2/2] hook + script permissions"
for f in "$REPO_DIR"/.githooks/* "$REPO_DIR"/scripts/*.sh "$REPO_DIR"/setup.sh; do
  [ -f "$f" ] || continue
  if [ ! -x "$f" ]; then
    chmod +x "$f"
    echo "  [repaired] chmod +x ${f#$REPO_DIR/}"
    repaired=$((repaired + 1))
  fi
done

if [ "$repaired" -gt 0 ]; then
  echo "repaired: $repaired"
else
  echo "all ok"
fi
