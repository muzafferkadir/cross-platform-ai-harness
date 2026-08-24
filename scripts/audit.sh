#!/usr/bin/env bash
# Periodic content sensor. verify.sh asks "is it broken?" (syntax/json/links);
# audit.sh asks "is it still consistent and current?" — a mechanical pre-pass a human
# (or an inferential agent) reads afterwards.
#
# Output line format:  <SEVERITY>\t<dimension>\t<location>\t<message>
#   FAIL  = a definite problem
#   CHECK = a candidate a human/agent should confirm (could be intentional)
#   INFO  = a signal, not necessarily wrong
#
# Modes:
#   bash scripts/audit.sh            full scan (default)
#   bash scripts/audit.sh fast       structure + attribution + secrets only
#   bash scripts/audit.sh due        is an audit due? (deterministic gate; see below)
#   bash scripts/audit.sh stamp "…"  record a completed audit in the log
set -euo pipefail
source "$(dirname "$0")/lib.sh"
PYTHON="$(py 2>/dev/null || true)"
cd "$REPO_DIR"

FAIL_COUNT=0
emit() { [ "$1" = FAIL ] && FAIL_COUNT=$((FAIL_COUNT + 1)); printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4"; }

AUDIT_LOG="$REPO_DIR/scripts/audit-log.md"
STALE_DAYS=10

# Date -> epoch, portable across BSD/macOS (date -j) and GNU/Linux (date -d).
to_epoch() { date -j -f "%Y-%m-%d" "$1" +%s 2>/dev/null || date -d "$1" +%s 2>/dev/null; }
last_audit_date() { [ -f "$AUDIT_LOG" ] && grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' "$AUDIT_LOG" | tail -1 || true; }

# --- due: is an audit due? (deterministic) -------------------------------
# DUE = (never audited OR last audit older than STALE_DAYS) AND (commits since then).
# exit 0 + "DUE …" => needed | exit 1 + "OK …" => not needed. Meant for a bootstrap
# step: run it, and if DUE, ask the user before spending model tokens on the scan.
mode_due() {
  local last days="inf" commits dirty
  last="$(last_audit_date)"
  if [ -z "$last" ]; then
    commits=$(git -C "$REPO_DIR" log --oneline 2>/dev/null | wc -l | tr -d ' ')
  else
    local now le; now=$(date +%s); le=$(to_epoch "$last" || echo 0)
    [ "$le" -gt 0 ] && days=$(( (now - le) / 86400 ))
    commits=$(git -C "$REPO_DIR" log --since="$last 00:00:00" --oneline 2>/dev/null | wc -l | tr -d ' ')
  fi
  # Uncommitted working-tree changes count too — otherwise a not-yet-committed leaf
  # could sit un-audited past the window.
  dirty=$(git -C "$REPO_DIR" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  local stale=0
  if [ -z "$last" ] || { [ "$days" != "inf" ] && [ "$days" -ge "$STALE_DAYS" ]; }; then stale=1; fi
  if [ "$stale" -eq 1 ] && { [ "$commits" -gt 0 ] || [ "$dirty" -gt 0 ]; }; then
    echo "DUE — last audit: ${last:-never} (${days} days), ${commits} commit(s) + ${dirty} uncommitted change(s) since. Ask the user before auditing."
    return 0
  fi
  echo "OK — last audit: ${last:-never} (${days} days), ${commits} commit(s) + ${dirty} uncommitted change(s). No audit needed."
  return 1
}

# --- stamp: record a completed audit -------------------------------------
mode_stamp() {
  local summary="${1:-audit completed}"
  [ -f "$AUDIT_LOG" ] || printf '# Audit Log\n\nCompleted audits. Format: `- YYYY-MM-DD HH:MM <machine>: <summary>`\n\n' > "$AUDIT_LOG"
  printf -- '- %s %s: %s\n' "$(date '+%Y-%m-%d %H:%M')" "$(machine)" "$summary" >> "$AUDIT_LOG"
  echo "[ok] audit-log updated: $summary"
}

MODE="${1:-scan}"
case "$MODE" in
  due)       mode_due; exit $? ;;
  stamp)     shift; mode_stamp "${1:-}"; exit 0 ;;
  scan|fast) : ;;
  *)         echo "unknown mode: $1 (scan|fast|due|stamp)" >&2; exit 2 ;;
esac

echo "== audit =="
echo "repo: $REPO_DIR"
echo "format: SEVERITY <tab> dimension <tab> location <tab> message"
echo ""

# --- [structure] leaf file conventions -----------------------------------
# machines/* and projects/* are stateful leaves: AGENTS.md + history.md required.
# tools/* and skills/* are guides: AGENTS.md required. Dirs whose name starts with
# '_' (templates) are skipped. Nesting is scanned one level deep.
for base in machines projects; do
  for d in "$base"/*/; do
    d="${d%/}"; [ -d "$d" ] || continue
    case "$(basename "$d")" in _*) continue ;; esac
    [ -f "$d/AGENTS.md" ]  || emit FAIL structure "$d" "AGENTS.md missing (leaf convention)"
    [ -f "$d/history.md" ] || emit FAIL structure "$d" "history.md missing (leaf convention)"
  done
done
for base in tools skills; do
  for d in "$base"/*/; do
    d="${d%/}"; [ -d "$d" ] || continue
    case "$(basename "$d")" in _*) continue ;; esac
    [ -f "$d/AGENTS.md" ] || emit FAIL structure "$d" "AGENTS.md missing (leaf convention)"
  done
done

# --- [attribution] AI-attribution traces in tracked content --------------
# Uses the single-source pattern from lib.sh (built from parts, so neither that file
# nor this one matches itself). Meta files that legitimately describe the rule are
# excluded — everything else (your real content) is scanned.
meta_re='^(README\.md|AGENTS\.md|HARNESS\.md|ONBOARDING\.md|scripts/lib\.sh|scripts/preflight\.sh|scripts/audit\.sh|\.githooks/commit-msg)$'
pat="$(attribution_pattern)"
while IFS= read -r f; do
  [ -n "$f" ] || continue
  case "$f" in .git/*) continue ;; esac
  printf '%s\n' "$f" | grep -qE "$meta_re" && continue
  if grep -qiE "$pat" "$REPO_DIR/$f" 2>/dev/null; then
    emit FAIL attribution "$f" "AI-attribution trace (see AGENTS.md -> Rules)"
  fi
done < <(git -C "$REPO_DIR" ls-files --cached --others --exclude-standard '*.md' '*.sh' '*.json' '*.yml' '*.yaml' '*.toml' 2>/dev/null)

# --- [secret] API-key shaped leaks ---------------------------------------
# Format match only (shared with preflight via lib.sh:secret_pattern). Gitignored
# files never enter the repo, so they aren't leaks; placeholder/example matches are
# ignored. A false FAIL here hides a real one, so the filtering matters.
# LIMITATION: this is a format-based backstop, not a guarantee — an unknown token
# shape, or a secret in a file type not listed below, will not be caught. The real
# rule is "no secrets in the repo" (AGENTS.md); this scan only helps you keep it.
secret_re="$(secret_pattern)"
while IFS= read -r line; do
  [ -n "$line" ] || continue
  f="${line%%:*}"
  # Skip config-templating lines (env interpolation), then filter by the MATCHED token
  # — not the whole line — so a real key can't hide behind an "example" comment.
  case "$line" in *'{env:'*|*'os.environ'*) continue ;; esac
  match="$(printf '%s' "$line" | grep -oE "$secret_re" | head -1)"
  case "$match" in *[Ee]xample*|*[Pp]laceholder*|*[Dd]ummy*|*[Rr]edacted*|*[Cc]hangeme*|*XXXX*|*your[-_]*) continue ;; esac
  git -C "$REPO_DIR" check-ignore -q "$f" 2>/dev/null && continue
  emit FAIL secret "$f" "possible API key leak (secret-shaped match)"
done < <(grep -rnIE "$secret_re" \
  --include='*.md' --include='*.sh' --include='*.json' --include='*.yml' --include='*.yaml' \
  --include='*.toml' --include='*.ini' --include='*.cfg' --include='*.conf' --include='*.txt' \
  --include='*.env*' --include='*.py' --include='*.js' --include='*.ts' \
  "$REPO_DIR" 2>/dev/null | grep -vE '/\.git/|/node_modules/' | sort -u -t: -k1,1 | head -20)

if [ "$MODE" != "fast" ]; then
  # --- [link] unresolved in-repo references ------------------------------
  # Backtick refs that start with a top-level dir and contain "/". Resolved against
  # both repo-root and the referencing file's dir. Unresolved = candidate. In
  # history.md a stale ref is expected (INFO); elsewhere it's a CHECK.
  if [ -n "$PYTHON" ]; then
    "$PYTHON" - <<'PY'
import re, os, glob
tops = ("machines/", "tools/", "projects/", "skills/", "scripts/", ".githooks/")
pat = re.compile(r'`([A-Za-z0-9_./-]+)`')
seen = set()
for f in glob.glob("**/*.md", recursive=True):
    if f.startswith(".git"):
        continue
    base = os.path.dirname(f)
    try:
        text = open(f, encoding="utf-8").read()
    except Exception:
        continue
    for m in pat.finditer(text):
        ref = m.group(1)
        if not (ref.startswith(tops) and "/" in ref):
            continue
        cands = [ref, os.path.normpath(os.path.join(base, ref))]
        if any(os.path.exists(c) for c in cands):
            continue
        key = (f, ref)
        if key in seen:
            continue
        seen.add(key)
        sev = "INFO" if f.endswith("history.md") else "CHECK"
        print(f"{sev}\tlink\t{f}\tunresolved in-repo reference: {ref}")
PY
  fi

  # --- [current] history staleness --------------------------------------
  # If a leaf's non-history files changed in git AFTER its last history date, the
  # history may be behind. A signal, not a failure.
  while IFS= read -r hist; do
    [ -f "$hist" ] || continue
    case "$hist" in */_*) continue ;; esac   # skip templates
    dir="$(dirname "$hist")"
    last_hist=$(grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' "$hist" | tail -1 || true)
    [ -z "$last_hist" ] && continue
    last_code=$(git -C "$REPO_DIR" log -1 --format=%cd --date=short -- "$dir" ":(exclude)$dir/history.md" 2>/dev/null || true)
    [ -z "$last_code" ] && continue
    if [[ "$last_code" > "$last_hist" ]]; then
      emit INFO current "$hist" "code changed ($last_code) after last history entry ($last_hist) — history may be behind"
    fi
  done < <(find . -name history.md -not -path './.git/*')
fi

echo ""
echo "== done =="
if [ "$FAIL_COUNT" -gt 0 ]; then
  echo "RESULT: FAIL ($FAIL_COUNT) — fix the FAIL rows above before committing."
  exit 1
fi
echo "RESULT: OK (no FAIL rows; review any CHECK/INFO signals)"
echo ""
echo "NOTE: stamp the audit -> bash scripts/audit.sh stamp \"<summary>\" (an un-stamped audit counts as half-done)"
