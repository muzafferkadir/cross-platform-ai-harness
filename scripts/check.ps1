# Sensor (Windows): the check.sh counterpart. Verifies the managed SSH aliases
# resolve and the core tools are present. Run it as the bootstrap self-check on
# Windows hosts:  powershell -ExecutionPolicy Bypass -File scripts/check.ps1
$ErrorActionPreference = "Stop"

$repo = Split-Path -Parent $PSScriptRoot
Write-Host "== harness check (windows) =="
Write-Host "repo: $repo"

# Required aliases come from the managed conf (single source of truth) so this list
# can't drift from install-ssh.ps1.
$src = Join-Path $repo "machines/ssh-aliases.conf"
# Real hosts = all tokens after "Host", excluding example-* (a fresh clone ships only
# examples; never auto-manage those).
$required = @()
if (Test-Path $src) {
  foreach ($line in Get-Content $src) {
    if ($line -match '^\s*[Hh]ost\s+(.+)$') {
      foreach ($nm in ($matches[1] -split '\s+')) {
        if ($nm -notlike 'example*') { $required += $nm }
      }
    }
  }
}

Write-Host ""
Write-Host "[1/2] ssh aliases"
if ($required.Count -eq 0) {
  Write-Host "  [skip] no real hosts in machines/ssh-aliases.conf yet (edit it, or single-machine setup)"
}
$missing = 0
foreach ($h in $required) {
  # `ssh -G <host>` exits 0 even for an UNDEFINED alias (it treats the name as a
  # literal hostname). The real test: the resolved hostname must differ from the
  # alias. Checking the exit code alone never reports a missing alias.
  $resolved = (& ssh -G $h 2>$null | Select-String -Pattern '^hostname (.+)$' |
    Select-Object -First 1)
  $val = if ($resolved) { $resolved.Matches.Groups[1].Value } else { "" }
  if ($val -and $val -ne $h) { Write-Host "  [ok] $h" }
  else { Write-Host "  [missing] $h"; $missing++ }
}
if ($missing -gt 0) {
  # Actually self-heal (mirror check.sh), don't just print the command.
  $installScript = Join-Path $PSScriptRoot "install-ssh.ps1"
  if (Test-Path $installScript) {
    & powershell -ExecutionPolicy Bypass -File $installScript | Out-Null
    # Re-verify: a successful sync doesn't prove the alias resolves. Check again.
    $still = 0
    foreach ($h in $required) {
      $r = (& ssh -G $h 2>$null | Select-String -Pattern '^hostname (.+)$' | Select-Object -First 1)
      $v = if ($r) { $r.Matches.Groups[1].Value } else { "" }
      if (-not ($v -and $v -ne $h)) { Write-Host "  [still-missing] $h"; $still++ }
    }
    if ($still -eq 0) { Write-Host "  [repaired] $missing alias(es) now resolve"; $missing = 0 }
    else { Write-Host "  [warn] $still alias(es) still unresolved after sync"; $missing = $still }
  } else {
    Write-Host "  repair: powershell -ExecutionPolicy Bypass -File scripts/install-ssh.ps1"
  }
}

Write-Host ""
Write-Host "[2/2] core tools"
$missingTools = 0
foreach ($t in @("ssh", "git", "rg")) {
  if (Get-Command $t -ErrorAction SilentlyContinue) { Write-Host "  [ok] $t" }
  else { Write-Host "  [missing] $t"; $missingTools++ }
}

Write-Host ""
if ($missing -gt 0 -or $missingTools -gt 0) {
  Write-Host "result: FAIL (aliases missing: $missing, tools missing: $missingTools)"
  exit 1
}
Write-Host "result: OK"
