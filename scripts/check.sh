#!/usr/bin/env bash
# Sensor + actuator: self-heal the harness. Measures drift, then repairs it.
# Idempotent — safe to run every session (it is step 3 of the bootstrap protocol).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

repaired=0
echo "== harness check =="
echo "repo: $REPO_DIR"
echo "machine: $(machine)"

echo "[1/3] tool symlinks -> AGENTS.md"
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

echo "[2/3] hook + script permissions"
for f in "$REPO_DIR"/.githooks/* "$REPO_DIR"/scripts/*.sh "$REPO_DIR"/setup.sh; do
  [ -f "$f" ] || continue
  if [ ! -x "$f" ]; then
    chmod +x "$f"
    echo "  [repaired] chmod +x ${f#$REPO_DIR/}"
    repaired=$((repaired + 1))
  fi
done

echo "[3/3] ssh aliases (self-heal)"
# Only if you keep managed aliases. `ssh -G <host>` exits 0 even for an UNDEFINED
# alias — it treats the name as a literal hostname — so the exit code proves nothing.
# The real test: the resolved hostname must differ from the alias name. If any managed
# alias is missing, re-sync from machines/ssh-aliases.conf. (This exact class of
# false-pass once let a broken alias go unnoticed for weeks — hence the inode/hostname
# checks that replaced the naive versions.)
conf="$REPO_DIR/machines/ssh-aliases.conf"
# Real hosts = every token after "Host", excluding example-* (a fresh clone ships only
# examples; we must never auto-write those into the user's ~/.ssh/config).
real_hosts() { awk 'tolower($1)=="host"{for(i=2;i<=NF;i++) if($i !~ /^example/) print $i}' "$conf"; }
if [ -f "$conf" ] && command -v ssh >/dev/null 2>&1 && [ -n "$(real_hosts)" ]; then
  missing=0
  while IFS= read -r host; do
    [ -n "$host" ] || continue
    resolved="$(ssh -G "$host" 2>/dev/null | awk '/^hostname /{print $2; exit}')"
    if [ -n "$resolved" ] && [ "$resolved" != "$host" ]; then
      echo "  [ok] $host"
    else
      echo "  [missing] $host"; missing=$((missing + 1))
    fi
  done < <(real_hosts)
  if [ "$missing" -gt 0 ]; then
    bash "$REPO_DIR/scripts/install-ssh.sh" >/dev/null || true
    # Re-verify: a "successful" sync doesn't prove the alias now resolves. Check again.
    still=0
    while IFS= read -r host; do
      [ -n "$host" ] || continue
      r="$(ssh -G "$host" 2>/dev/null | awk '/^hostname /{print $2; exit}')"
      [ -n "$r" ] && [ "$r" != "$host" ] || { echo "  [still-missing] $host"; still=$((still + 1)); }
    done < <(real_hosts)
    if [ "$still" -eq 0 ]; then
      echo "  [repaired] $missing alias(es) now resolve"
    else
      echo "  [warn] $still alias(es) still unresolved after sync — check machines/ssh-aliases.conf"
    fi
    repaired=$((repaired + missing))
  fi
else
  echo "  [skip] no real hosts in machines/ssh-aliases.conf yet (edit it, or single-machine setup)"
fi

if [ "$repaired" -gt 0 ]; then
  echo "repaired: $repaired"
else
  echo "all ok"
fi
