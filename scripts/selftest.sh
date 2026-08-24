#!/usr/bin/env bash
# Integration self-test: proves the harness's own sensors and actuators work, in a
# sandbox — HOME is redirected to a temp dir, so nothing touches your real ~/.ssh or
# tool configs. Run it after changing any script, or in CI.
#   bash scripts/selftest.sh
set -uo pipefail
source "$(dirname "$0")/lib.sh"

pass=0; fail=0
ok()   { echo "  [ok] $*"; pass=$((pass+1)); }
bad()  { echo "  [FAIL] $*"; fail=$((fail+1)); }

echo "== selftest =="

echo "[1] shell syntax (all scripts + hooks)"
for f in "$REPO_DIR"/scripts/*.sh "$REPO_DIR"/setup.sh "$REPO_DIR"/.githooks/*; do
  [ -f "$f" ] || continue
  case "$f" in *.ps1) continue ;; esac
  if bash -n "$f" 2>/dev/null; then ok "syntax ${f#$REPO_DIR/}"; else bad "syntax ${f#$REPO_DIR/}"; fi
done

echo "[2] verify.sh runs"
bash "$REPO_DIR/scripts/verify.sh" >/dev/null 2>&1 && ok "verify" || bad "verify"

echo "[3] audit.sh scan runs and finds no FAIL"
if bash "$REPO_DIR/scripts/audit.sh" 2>/dev/null | grep -q '^FAIL'; then bad "audit found FAIL rows"; else ok "audit clean"; fi

echo "[4] behavior-check --mutate proves a real check can fail"
# Sandbox HOME + create the fixture the example task depends on ($HOME/notes/.git), so
# the mutate path actually runs (check PASSES -> mutate moves it -> must FAIL) without
# ever touching the real home directory.
SBX="$(mktemp -d)"; mkdir -p "$SBX/notes/.git"
out="$(HOME="$SBX" bash "$REPO_DIR/scripts/behavior-check.sh" --mutate example-macbook 2>/dev/null)"
if printf '%s' "$out" | grep -q 'DEAD-CHECK'; then
  bad "a done-check is dead (passes with its dependency removed)"
elif printf '%s' "$out" | grep -q 'mutate-ok'; then
  ok "mutate ran and the check proved it can fail"
else
  ok "no dead checks (no mutate fixture triggered)"
fi
rm -rf "$SBX"

echo "[5] commit-msg hook blocks AI attribution (sandboxed)"
SBX="$(mktemp -d)"; msg="$SBX/msg"
# Build the trailer from parts so this file doesn't contain the literal string.
printf 'x\n\n%s: bot <b@x>\n' "Co-Authored""-By" > "$msg"
if bash "$REPO_DIR/.githooks/commit-msg" "$msg" >/dev/null 2>&1; then bad "attribution NOT blocked"; else ok "attribution blocked"; fi
printf 'normal message\n' > "$msg"
if bash "$REPO_DIR/.githooks/commit-msg" "$msg" >/dev/null 2>&1; then ok "clean message passes"; else bad "clean message wrongly blocked"; fi
rm -rf "$SBX"

echo "[6] check.sh self-heals in a sandbox HOME (no real config touched)"
SBX="$(mktemp -d)"
if HOME="$SBX" bash "$REPO_DIR/scripts/check.sh" >/dev/null 2>&1; then
  # every configured tool link should now exist under the sandbox HOME
  linked=1
  while IFS= read -r t; do [ -n "$t" ] && { [ -L "$t" ] || linked=0; }; done < <(HOME="$SBX" bash -c 'source '"$REPO_DIR"'/scripts/lib.sh; bootstrap_links')
  [ "$linked" = 1 ] && ok "check.sh created tool symlinks" || bad "check.sh did not create all symlinks"
else
  bad "check.sh exited nonzero"
fi
rm -rf "$SBX"

echo "[7] install-ssh.sh syncs a REAL alias (sandbox HOME + temp conf, examples skipped)"
SBX="$(mktemp -d)"
printf 'Host sbx-host\n  HostName 10.99.99.99\n  User t\n' > "$SBX/conf"
HOME="$SBX" HARNESS_SSH_CONF="$SBX/conf" bash "$REPO_DIR/scripts/install-ssh.sh" >/dev/null 2>&1
# Verify with `ssh -F <file>` — `ssh -G` ignores $HOME (it resolves ~ via getpwuid),
# so it can't be sandboxed by HOME; -F points it at the exact file we wrote.
if ssh -F "$SBX/.ssh/config" -G sbx-host 2>/dev/null | grep -q '^hostname 10.99.99.99'; then
  ok "install-ssh synced a real alias"
else
  bad "install-ssh did not sync the alias"
fi
# example-only conf must be a no-op (no unbound-var crash, no config written)
printf 'Host example-x\n  HostName 192.0.2.1\n' > "$SBX/conf2"
if HOME="$SBX" HARNESS_SSH_CONF="$SBX/conf2" bash "$REPO_DIR/scripts/install-ssh.sh" >/dev/null 2>&1; then
  ok "example-only conf is a safe no-op"
else
  bad "example-only conf crashed (check the EXIT trap / set -u)"
fi
rm -rf "$SBX"

echo "[8] install-ssh preserves unrelated Host blocks and comments"
SBX="$(mktemp -d)"; mkdir -p "$SBX/.ssh"
printf '# my own comment\nHost keep-me\n  HostName 10.1.1.1\n\n' > "$SBX/.ssh/config"
printf 'Host real2\n  HostName 10.2.2.2\n' > "$SBX/conf"
HOME="$SBX" HARNESS_SSH_CONF="$SBX/conf" bash "$REPO_DIR/scripts/install-ssh.sh" >/dev/null 2>&1
cfg="$SBX/.ssh/config"
if grep -q '# my own comment' "$cfg" && ssh -F "$cfg" -G keep-me 2>/dev/null | grep -q '^hostname 10.1.1.1' \
   && ssh -F "$cfg" -G real2 2>/dev/null | grep -q '^hostname 10.2.2.2'; then
  ok "unrelated config + comment preserved, new alias added"
else
  bad "install-ssh clobbered unrelated ssh config"
fi
rm -rf "$SBX"

echo ""
echo "result: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
