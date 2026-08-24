#!/usr/bin/env bash
# Actuator: scaffold a new leaf from its _template, so onboarding (or you) doesn't
# hand-copy files. Idempotent — refuses to overwrite an existing leaf.
#
#   bash scripts/new-leaf.sh machine <host>
#   bash scripts/new-leaf.sh tool <name>
#   bash scripts/new-leaf.sh skill <name>
#   bash scripts/new-leaf.sh project <name>
#
# After scaffolding it prints the routing row to paste into AGENTS.md, and (for a
# machine) reminds you to fill inventory with scripts/inventory.sh.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

kind="${1:-}"; name="${2:-}"
case "$kind" in machine|tool|skill|project) : ;; *) echo "usage: new-leaf.sh <machine|tool|skill|project> <name>" >&2; exit 2 ;; esac
[ -n "$name" ] || { echo "usage: new-leaf.sh $kind <name>" >&2; exit 2; }
case "$name" in _*|*/*) echo "invalid name: '$name'" >&2; exit 2 ;; esac

base="${kind}s"                                 # machine -> machines, etc.
tmpl="$REPO_DIR/$base/_template"
dest="$REPO_DIR/$base/$name"
[ -d "$tmpl" ] || { echo "no template at $base/_template" >&2; exit 1; }
[ -e "$dest" ] && { echo "[skip] $base/$name already exists — nothing overwritten"; exit 0; }

cp -R "$tmpl" "$dest"
# Replace the <name>/<host> placeholders in the copied files.
for f in "$dest"/*.md; do
  [ -f "$f" ] || continue
  tmp="$f.tmp.$$"
  sed -e "s/<host>/$name/g" -e "s/<name>/$name/g" "$f" > "$tmp" && mv "$tmp" "$f"
done

echo "[ok] created $base/$name/ from _template"
echo ""
echo "next:"
echo "  1) fill $base/$name/AGENTS.md"
[ "$kind" = machine ] && echo "     inventory:  bash scripts/inventory.sh >> $base/$name/AGENTS.md   (then tidy the table)"
echo "  2) add a routing row to AGENTS.md -> Routing:"
echo "       | <keyword for $name> | \`$base/$name/AGENTS.md\` |"
