#!/usr/bin/env bash
# Read-only: one place to see what every machine still has open. The cross-machine
# awareness that stops one host forgetting a task another host queued for it.
#
#   bash scripts/dashboard.sh              all machines
#   bash scripts/dashboard.sh <machine>    just one
set -euo pipefail
source "$(dirname "$0")/lib.sh"
PYTHON="$(py 2>/dev/null || true)"
FILTER="${1:-}"

echo "== dashboard — open tasks per machine =="
echo "date: $(date '+%Y-%m-%d %H:%M')"
echo ""

found=0
for todo in "$REPO_DIR/machines"/*/TODO.md; do
  [ -f "$todo" ] || continue
  m=$(basename "$(dirname "$todo")")
  case "$m" in _*) continue ;; esac   # skip templates
  [ -n "$FILTER" ] && [ "$m" != "$FILTER" ] && continue
  found=1

  # Count/list only top-level tasks: a "## title" whose next checkbox is [ ]. Falls
  # back to a plain grep if no Python is available.
  if [ -n "$PYTHON" ]; then
    "$PYTHON" - "$todo" "$m" <<'PY'
import sys
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
machine = sys.argv[2]
title = ""; openrows = []; done = 0
for ln in lines:
    s = ln.strip()
    if s.startswith("## "):
        title = s[3:].strip()
    elif s.startswith("- [x]") or s.startswith("- [X]"):
        done += 1
    elif s.startswith("- [ ]"):
        openrows.append(title or s[5:].strip())
if not openrows:
    print(f"{machine:<20} clean ({done} done)")
else:
    print(f"{machine:<20} {len(openrows)} open, {done} done")
    for t in openrows:
        print(f"    [ ] {t[:72]}")
PY
  else
    open_n=$(grep -c '^- \[ \]' "$todo" 2>/dev/null || echo 0)
    done_n=$(grep -c '^- \[x\]' "$todo" 2>/dev/null || echo 0)
    printf "%-20s %s open, %s done\n" "$m" "$open_n" "$done_n"
  fi
done

[ "$found" = 0 ] && echo "(no machine TODO files found)"
echo ""
echo "detail: machines/<machine>/TODO.md   ·   is an audit due? bash scripts/audit.sh due"
