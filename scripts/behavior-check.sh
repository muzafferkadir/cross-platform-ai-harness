#!/usr/bin/env bash
# Sensor: run each TODO's done-condition and compare it to the checkbox.
#   [x] but the command FAILS  -> REGRESSION (it came back)
#   [ ] but the command PASSES -> ALREADY_DONE (finished, not marked)
#
# --mutate is the "is this check even real?" test. A done-check that can only ever
# say "ok" is a dead test. If a task declares a `mutate:` path, --mutate temporarily
# moves that path aside, reruns the done-check, and expects it to FAIL. Still passing
# = DEAD-CHECK. The move is a single same-dir `mv` with a restore trap, so a crash
# can't lose your file.
#
# TODO format (see machines/_template/TODO.md):
#   ## title
#   done-check: `shell command, exit 0 only when truly done`
#   mutate: `path the check depends on`   (optional; enables --mutate for this task)
#   - [ ]     (or - [x])
set -uo pipefail
source "$(dirname "$0")/lib.sh"

MUTATE=0; MACHINE=""
for a in "$@"; do
  case "$a" in
    --mutate) MUTATE=1 ;;
    *)        MACHINE="$a" ;;
  esac
done
MACHINE="${MACHINE:-$(machine)}"
TODO="$REPO_DIR/machines/$MACHINE/TODO.md"
[ -f "$TODO" ] || { echo "no TODO for machine '$MACHINE' ($TODO)"; exit 0; }

hdr=""; [ "$MUTATE" = 1 ] && hdr=" --mutate"
echo "== behavior-check ($MACHINE)$hdr =="
[ "$MUTATE" = 1 ] && echo "mode: --mutate (proving done-checks can actually fail)"

title=""; cmd=""; mut=""; issues=0; in_comment=0

# Expand a leading ~ or $HOME in a mutate path, without eval.
expand_path() { case "$1" in "~"*) printf '%s' "${1/#\~/$HOME}";; *) printf '%s' "${1//\$HOME/$HOME}";; esac; }

run_mutate() {  # title, cmd, mutate-path
  local t="$1" c="$2" p; p="$(expand_path "$3")"
  [ -n "$p" ] || return 0
  if [ ! -e "$p" ]; then
    echo "  [mutate-skip] $t (mutate path not present: $p)"; return 0
  fi
  local moved="$p.behcheck-mutate-$$"
  mv "$p" "$moved" || { echo "  [mutate-skip] $t (could not move $p)"; return 0; }
  trap 'mv "$moved" "$p" 2>/dev/null' EXIT INT TERM
  if bash -c "$c" >/dev/null 2>&1; then
    echo "  [DEAD-CHECK] $t (still passes with $p moved away — check proves nothing)"
    issues=$((issues + 1))
  else
    echo "  [mutate-ok] $t (fails when $p is gone — the check is real)"
  fi
  mv "$moved" "$p" 2>/dev/null
  trap - EXIT INT TERM
}

while IFS= read -r line; do
  case "$line" in *"<!--"*) in_comment=1 ;; esac
  if [ "$in_comment" = 1 ]; then
    case "$line" in *"-->"*) in_comment=0 ;; esac
    continue
  fi
  case "$line" in
    "## "*)          title="${line#\#\# }"; cmd=""; mut="" ;;
    "done-check: "*) cmd="${line#done-check: }"; cmd="${cmd//\`/}" ;;
    "mutate: "*)     mut="${line#mutate: }";   mut="${mut//\`/}" ;;
    *"- ["*)
      [ -n "$cmd" ] || continue
      checked=no; case "$line" in *"- [x]"*|*"- [X]"*) checked=yes ;; esac
      if bash -c "$cmd" >/dev/null 2>&1; then passes=yes; else passes=no; fi
      if [ "$checked" = yes ] && [ "$passes" = no ]; then
        echo "  [REGRESSION] $title  (marked done, check fails)"; issues=$((issues + 1))
      elif [ "$checked" = no ] && [ "$passes" = yes ]; then
        echo "  [ALREADY_DONE] $title  (check passes, not marked)"; issues=$((issues + 1))
      else
        echo "  [ok] $title"
      fi
      # Only mutate checks that currently PASS — one that already fails has nothing
      # left to prove (it has shown it can fail).
      [ "$MUTATE" = 1 ] && [ "$passes" = yes ] && run_mutate "$title" "$cmd" "$mut"
      cmd=""; mut=""
      ;;
  esac
done < "$TODO"

[ "$issues" -eq 0 ] && echo "all consistent" || { echo "issues: $issues"; exit 1; }
