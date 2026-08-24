# Actuator (Windows): sync managed SSH aliases into %USERPROFILE%\.ssh\config.
# Mirror of install-ssh.sh. Source of truth is machines/ssh-aliases.conf.
#   powershell -ExecutionPolicy Bypass -File scripts/install-ssh.ps1
# EXAMPLE hosts (name starts with "example-") are skipped — a fresh clone ships only
# examples, and writing those into a real ssh config would be junk.
$ErrorActionPreference = "Stop"

$repo = Split-Path -Parent $PSScriptRoot
$src  = Join-Path $repo "machines/ssh-aliases.conf"
if (-not (Test-Path $src)) { Write-Host "no $src - nothing to sync"; exit 0 }

# Drop example-* Host blocks; keep comments + real hosts.
$real = New-Object System.Collections.Generic.List[string]
$skip = $false
foreach ($line in Get-Content $src) {
  if ($line -match '^\s*[Hh]ost\s+(.+)$') {
    $names = ($matches[1] -split '\s+')
    $skip = ($names | Where-Object { $_ -like 'example*' }).Count -gt 0
    if ($skip) { continue }
    $real.Add($line); continue
  }
  if ($skip) { continue }
  $real.Add($line)
}

# Every host name we manage (all tokens after "Host").
$managed = @()
foreach ($line in $real) {
  if ($line -match '^\s*[Hh]ost\s+(.+)$') { $managed += ($matches[1] -split '\s+') }
}
if ($managed.Count -eq 0) {
  Write-Host "[skip] machines/ssh-aliases.conf has only example hosts - edit it with your own first"
  exit 0
}

$sshDir = Join-Path $env:USERPROFILE ".ssh"
$config = Join-Path $sshDir "config"
if (-not (Test-Path $sshDir)) { New-Item -ItemType Directory -Path $sshDir | Out-Null }
if (-not (Test-Path $config)) { New-Item -ItemType File -Path $config | Out-Null }

$begin = "# >>> harness managed ssh aliases >>>"
$end   = "# <<< harness managed ssh aliases <<<"

# 1) drop previous managed block
$kept = New-Object System.Collections.Generic.List[string]
$inBlock = $false
foreach ($line in Get-Content $config) {
  if ($line -eq $begin) { $inBlock = $true; continue }
  if ($line -eq $end)   { $inBlock = $false; continue }
  if (-not $inBlock)    { $kept.Add($line) }
}

# 2) drop un-managed Host blocks that reuse a managed name
$out = New-Object System.Collections.Generic.List[string]
$skip = $false
foreach ($line in $kept) {
  if ($line -match '^[Hh]ost\s+(.+)$') {
    $names = ($matches[1] -split '\s+')
    $skip = $false
    foreach ($nm in $names) { if ($managed -contains $nm) { $skip = $true; break } }
    if ($skip) { continue }
    $out.Add($line); continue
  }
  if ($skip) { continue }
  $out.Add($line)
}

# 3) append current managed block (real hosts only)
$out.Add("")
$out.Add($begin)
$real | ForEach-Object { $out.Add($_) }
$out.Add($end)

# Back up the previous config before overwriting (step 2 can drop shadowing blocks).
Copy-Item -Path $config -Destination "$config.harness-bak" -Force -ErrorAction SilentlyContinue
Set-Content -Path $config -Value $out -Encoding UTF8
Write-Host "[ok] synced $($managed.Count) managed alias(es) into $config (backup: $config.harness-bak)"
Write-Host "     verify: ssh -G <host> | Select-String '^hostname '"
