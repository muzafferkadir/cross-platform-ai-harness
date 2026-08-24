#!/usr/bin/env bash
# Actuator: sync the managed SSH aliases into ~/.ssh/config, idempotently.
# Source of truth is machines/ssh-aliases.conf — edit that, then run this.
#
# It (1) removes the previous managed block, (2) removes any UN-managed Host block
# that reuses a managed name (so an old hand-written alias can't shadow the new one),
# then (3) appends the current block between markers. Safe to run repeatedly.
#
# EXAMPLE hosts (name starts with "example-") are skipped on purpose: a freshly
# cloned repo ships only examples, and writing those into your real ~/.ssh/config
# would be junk. Rename/replace them with your own hosts and they start syncing.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

# Source of truth (overridable for tests via HARNESS_SSH_CONF).
SRC="${HARNESS_SSH_CONF:-$REPO_DIR/machines/ssh-aliases.conf}"
[ -f "$SRC" ] || { echo "no $SRC — nothing to sync"; exit 0; }

# Init temp vars BEFORE the trap so an early exit (only example hosts) doesn't hit an
# unbound variable under `set -u`.
REAL="$(mktemp)"; tmp1=""; tmp2=""
trap 'rm -f "$REAL" "$tmp1" "$tmp2" 2>/dev/null' EXIT
awk '
  tolower($1)=="host" {
    skip=0; for (i=2;i<=NF;i++) if ($i ~ /^example/) { skip=1; break }
    if (skip) next; print; next
  }
  skip { next } { print }
' "$SRC" > "$REAL"

# All host names we manage (every token after "Host", so "Host a b" tracks both).
managed_hosts="$(awk 'tolower($1)=="host"{for(i=2;i<=NF;i++) print $i}' "$REAL" | tr '\n' ' ')"
if [ -z "${managed_hosts// }" ]; then
  echo "[skip] machines/ssh-aliases.conf has only example hosts — edit it with your own first"
  exit 0
fi

SSH_DIR="$HOME/.ssh"; CONFIG="$SSH_DIR/config"
mkdir -p "$SSH_DIR"; chmod 700 "$SSH_DIR"; touch "$CONFIG"

BEGIN="# >>> harness managed ssh aliases >>>"
END="# <<< harness managed ssh aliases <<<"

tmp1="$(mktemp)"; tmp2="$(mktemp)"

# 1) strip the previous managed block (between markers)
awk -v b="$BEGIN" -v e="$END" '
  $0==b {inb=1; next} $0==e {inb=0; next} !inb {print}
' "$CONFIG" > "$tmp1"

# 2) drop un-managed Host blocks that reuse a managed name
awk -v hosts="$managed_hosts" '
  BEGIN { n=split(hosts,a," "); for(i=1;i<=n;i++) mgd[a[i]]=1; skip=0 }
  /^[Hh]ost[ \t]+/ {
    skip=0
    for (i=2;i<=NF;i++) if ($i in mgd) { skip=1; break }
    if (skip) next; print; next
  }
  skip { next } { print }
' "$tmp1" > "$tmp2"

# 3) append the current managed block (real hosts only)
{ printf '\n%s\n' "$BEGIN"; cat "$REAL"; printf '%s\n' "$END"; } >> "$tmp2"
# Back up the previous config before overwriting (step 2 can drop shadowing blocks).
cp "$CONFIG" "$CONFIG.harness-bak" 2>/dev/null || true
mv "$tmp2" "$CONFIG"; chmod 600 "$CONFIG"

n=$(printf '%s' "$managed_hosts" | wc -w | tr -d ' ')
echo "[ok] synced $n managed alias(es) into $CONFIG (backup: $CONFIG.harness-bak)"
echo "     verify: ssh -G <host> | grep -m1 '^hostname '"
