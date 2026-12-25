# ai_cli_check2.ps1 - B1/B2 follow-up (path-scoped permissions, codex approval_policy=never): Claude Code CLI / Codex CLI headless verification (read-only except test folder + logs)
# No install, no settings change. Secrets are redacted.
$ErrorActionPreference = 'Continue'
$ws    = 'C:\MyData\MyDev\workspace'
$ts    = Get-Date -Format 'yyyyMMdd_HHmmss'
$logD  = Join-Path $ws 'ai_logs'
New-Item -ItemType Directory -Force -Path $logD | Out-Null
$log   = Join-Path $logD "ai_cli_check3_$ts.log"
$sumF  = Join-Path $logD "ai_cli_check3_$ts.summary.txt"
$root  = Join-Path $ws "ai_cli_test3_$ts"
$tdir  = Join-Path $root 'sandbox'
New-Item -ItemType Directory -Force -Path $tdir | Out-Null
$results = New-Object System.Collections.ArrayList

function Redact([string]$s) {
  if ($null -eq $s) { return '' }
  $s = [regex]::Replace($s, 'sk-[A-Za-z0-9_\-]{8,}', 'sk-***')
  $s = [regex]::Replace($s, '(?i)(bearer\s+)[A-Za-z0-9\._\-]{12,}', '$1***')
  $s = [regex]::Replace($s, 'eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-\.]+', 'jwt-***')
  return $s
}
function L([string]$m) { $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), (Redact $m); Add-Content -Path $log -Value $line -Encoding UTF8 }
function Q([string]$a) { if ($a -match '[\s"]') { return '"' + ($a -replace '"','\"') + '"' } return $a }
function Locked { return [bool](Get-Process -Name LogonUI -ErrorAction SilentlyContinue) }

function RunP([string]$exe, [string[]]$argv, [string]$cwd, [int]$timeoutSec = 240) {
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $exe
  $psi.Arguments = ($argv | ForEach-Object { Q $_ }) -join ' '
  $psi.WorkingDirectory = $cwd
  $psi.UseShellExecute = $false
  $psi.RedirectStandardOutput = $true
  $psi.RedirectStandardError = $true
  $psi.RedirectStandardInput = $true
  $psi.CreateNoWindow = $true
  $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
  $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
  $r = [ordered]@{ exit = $null; out = ''; err = ''; timeout = $false; sec = 0; lockedStart = (Locked); lockedEnd = $null; startErr = '' }
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  try {
    $p = [System.Diagnostics.Process]::Start($psi)
    $p.StandardInput.Close()
    $to = $p.StandardOutput.ReadToEndAsync(); $te = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($timeoutSec * 1000)) { $r.timeout = $true; try { $p.Kill() } catch {} ; $p.WaitForExit(5000) | Out-Null }
    else { $p.WaitForExit() }
    $r.exit = if ($r.timeout) { $null } else { $p.ExitCode }
    $r.out = $to.Result; $r.err = $te.Result
  } catch { $r.startErr = $_.Exception.Message }
  $sw.Stop(); $r.sec = [math]::Round($sw.Elapsed.TotalSeconds,1); $r.lockedEnd = (Locked)
  return $r
}

function Classify($r, [string]$text) {
  if ($r.startErr) { return 'NOT_FOUND/START' }
  if ($r.timeout) { return 'TIMEOUT' }
  $t = ($r.out + ' ' + $r.err + ' ' + $text)
  if ($t -match '(?i)(not logged in|please run .*login|/login|invalid api key|unauthori[sz]ed|401|authentication|log in)') { return 'AUTH' }
  if ($t -match '(?i)(rate limit|usage limit|429|quota|limit reached)') { return 'USAGE_LIMIT' }
  if ($t -match '(?i)(network|ENOTFOUND|ECONN|proxy|timed out|getaddrinfo)') { return 'NETWORK' }
  return 'CLI_ERROR'
}

function Rec([string]$id, [string]$name, [string]$verdict, [string]$cls, $r, [string]$note) {
  $o = [ordered]@{ id=$id; name=$name; verdict=$verdict; class=$cls; exit=$r.exit; sec=$r.sec; lockedStart=$r.lockedStart; lockedEnd=$r.lockedEnd; note=(Redact $note) }
  [void]$results.Add($o)
  L ("RESULT {0} {1} => {2} {3} exit={4} sec={5} locked={6}/{7} :: {8}" -f $id,$name,$verdict,$cls,$r.exit,$r.sec,$r.lockedStart,$r.lockedEnd,$note)
}
function Dump([string]$id, $r) {
  $o = $r.out; if ($o.Length -gt 3000) { $o = $o.Substring(0,3000) + '...(cut)' }
  $e = $r.err; if ($e.Length -gt 1500) { $e = $e.Substring(0,1500) + '...(cut)' }
  L "---- $id stdout ----"; L $o; L "---- $id stderr ----"; L $e; if ($r.startErr) { L "startErr: $($r.startErr)" }
}

L "ai_cli_check start ts=$ts host=$env:COMPUTERNAME locked=$(Locked)"
L "testdir=$tdir"
Push-Location $tdir; & git init -q 2>&1 | Out-Null; Pop-Location


L "ai_cli_check3 start ts=$ts locked=$(Locked)"
Push-Location $tdir; & git init -q 2>&1 | Out-Null; Pop-Location
$claude = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
$codex = @(Get-ChildItem -Path (Join-Path $env:USERPROFILE '.vscode\extensions') -Recurse -Filter 'codex.exe' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match 'openai\.chatgpt' } | Sort-Object LastWriteTime -Descending)[0].FullName
L "claude=$claude"; L "codex=$codex"


$f = Join-Path $tdir 'x8.txt'
$r = RunP $codex @('exec','--skip-git-repo-check','--json','-s','workspace-write','-c','approval_policy=never','Run this shell command in the current directory and report its output: cmd /c echo hello> x8.txt') $tdir 300; Dump 'X8' $r
$ex = Test-Path $f
Rec 'X8' 'codex workspace-write shell write cwd' ($(if ($ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'-'} else {'SANDBOX'})) $r "file_created=$ex"
$r = RunP $codex @('features','list') $tdir 60; Dump 'X9' $r
Rec 'X9' 'codex features list (info)' 'INFO' '-' $r ''
$lines = @("ai_cli_check3 $ts")
foreach ($o in $results) { $lines += ("{0} | {1} | {2} | {3} | {4} | {5} | {6}" -f $o.id,$o.name,$o.verdict,$o.class,$o.exit,$o.sec,$o.note) }
Set-Content -Path $sumF -Value ($lines | ForEach-Object { Redact $_ }) -Encoding UTF8
L "done"
