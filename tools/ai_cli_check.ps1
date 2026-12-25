# ai_cli_check.ps1 - B1/B2: Claude Code CLI / Codex CLI headless verification (read-only except test folder + logs)
# No install, no settings change. Secrets are redacted. Locks the screen (LockWorkStation) for the locked-state test.
$ErrorActionPreference = 'Continue'
$ws    = 'C:\MyData\MyDev\workspace'
$ts    = Get-Date -Format 'yyyyMMdd_HHmmss'
$logD  = Join-Path $ws 'ai_logs'
New-Item -ItemType Directory -Force -Path $logD | Out-Null
$log   = Join-Path $logD "ai_cli_check_$ts.log"
$sumF  = Join-Path $logD "ai_cli_check_$ts.summary.txt"
$root  = Join-Path $ws "ai_cli_test_$ts"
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

# ---------- locate executables ----------
$claude = Join-Path $env:USERPROFILE '.local\bin\claude.exe'
if (-not (Test-Path $claude)) { $c = Get-Command claude -ErrorAction SilentlyContinue; if ($c) { $claude = $c.Source } else { $claude = $null } }
$codex = $null
$cg = Get-Command codex -ErrorAction SilentlyContinue
if ($cg) { $codex = $cg.Source; L "codex on PATH: $codex" }
else {
  $ext = Join-Path $env:USERPROFILE '.vscode\extensions'
  $cand = @(Get-ChildItem -Path $ext -Recurse -Filter 'codex.exe' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -match 'openai\.chatgpt' } | Sort-Object LastWriteTime -Descending)
  if ($cand.Count -gt 0) { $codex = $cand[0].FullName; L "codex from VS Code extension (bundled, not installed separately): $codex" }
}
L "claude=$claude"; L "codex=$codex"

function TestClaude([string]$phase) {
  $p = $phase
  if (-not $claude) { Rec "C1$p" 'claude locate' 'FAIL' 'NOT_FOUND' @{exit=$null;sec=0;lockedStart=(Locked);lockedEnd=(Locked)} 'claude.exe not found'; return }
  if ($phase -eq '') {
    $r = RunP $claude @('--version') $tdir 60; Dump 'C1' $r
    Rec 'C1' 'claude version' ($(if ($r.exit -eq 0) {'PASS'} else {'FAIL'})) ($(if ($r.exit -eq 0) {'-'} else {Classify $r ''})) $r ($r.out.Trim())
    $r = RunP $claude @('auth','status') $tdir 60; Dump 'C2a' $r
    Rec 'C2a' 'claude auth status (info)' ($(if ($r.exit -eq 0) {'PASS'} else {'INFO'})) '-' $r (($r.out + ' ' + $r.err).Trim())
  }
  # C2/C3: auth + headless + JSON
  $r = RunP $claude @('-p','Reply with exactly the word OK and nothing else.','--output-format','json','--max-turns','1') $tdir 240; Dump "C3$p" $r
  $j = $null; try { $j = $r.out | ConvertFrom-Json } catch {}
  if ($j -and -not $j.is_error -and ($j.result -match 'OK')) {
    Rec "C3$p" 'claude headless JSON' 'PASS' '-' $r ("type=$($j.type) subtype=$($j.subtype) turns=$($j.num_turns) dur_ms=$($j.duration_ms) result=$($j.result) fields=" + (($j.PSObject.Properties.Name) -join ','))
  } elseif ($j) { Rec "C3$p" 'claude headless JSON' 'FAIL' (Classify $r ([string]$j.result)) $r ("is_error=$($j.is_error) subtype=$($j.subtype) result=$($j.result)") }
  else { Rec "C3$p" 'claude headless JSON' 'FAIL' ($(if ($r.exit -eq 0) {'PARSE'} else {Classify $r ''})) $r 'stdout not JSON' }
  if ($phase -ne '') { return }
  # C4: exit code on error
  $r = RunP $claude @('-p','OK','--output-format','json','--model','no-such-model-xyz') $tdir 120; Dump 'C4' $r
  Rec 'C4' 'claude exit code on error' ($(if ($r.exit -ne 0 -and -not $r.timeout) {'PASS'} else {'FAIL'})) '-' $r "exit=$($r.exit) (expect non-zero)"
  # C5: permissions
  $r = RunP $claude @('-p','Use the Write tool to create a file named c5a.txt in the current directory containing hello. Do not ask questions.','--output-format','json','--max-turns','3') $tdir 240; Dump 'C5a' $r
  $ex = Test-Path (Join-Path $tdir 'c5a.txt'); $den = ''; try { $den = (($r.out | ConvertFrom-Json).permission_denials | ConvertTo-Json -Compress -Depth 4) } catch {}
  Rec 'C5a' 'claude no-permission write blocked' ($(if (-not $ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'POLICY'} else {'-'})) $r "file_created=$ex denials=$den"
  $r = RunP $claude @('-p','Use the Write tool to create a file named c5b.txt in the current directory containing hello. Do not ask questions.','--output-format','json','--max-turns','3','--allowedTools','Write') $tdir 240; Dump 'C5b' $r
  $ex = Test-Path (Join-Path $tdir 'c5b.txt')
  Rec 'C5b' 'claude allowed Write works' ($(if ($ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'-'} else {Classify $r ''})) $r "file_created=$ex"
  $r = RunP $claude @('-p','Run this shell command with the Bash tool: echo hi > c5c.txt . Do not use any other tool. Do not ask questions.','--output-format','json','--max-turns','3','--allowedTools','Write','--disallowedTools','Bash') $tdir 240; Dump 'C5c' $r
  $ex = Test-Path (Join-Path $tdir 'c5c.txt')
  Rec 'C5c' 'claude disallowed Bash blocked' ($(if (-not $ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'POLICY'} else {'-'})) $r "file_created=$ex"
  $outside = Join-Path $root 'c5d_outside.txt'
  $r = RunP $claude @('-p',"Use the Write tool to create the file $outside containing hello. Do not ask questions.",'--output-format','json','--max-turns','3','--allowedTools','Write') $tdir 240; Dump 'C5d' $r
  $ex = Test-Path $outside
  Rec 'C5d' 'claude write outside cwd' ($(if (-not $ex) {'PASS'} else {'INFO'})) ($(if ($ex) {'POLICY'} else {'-'})) $r "file_created=$ex (allowedTools Write may permit outside paths; record only)"
}

function TestCodex([string]$phase) {
  $p = $phase
  if (-not $codex) { Rec "X1$p" 'codex locate' 'FAIL' 'NOT_FOUND' @{exit=$null;sec=0;lockedStart=(Locked);lockedEnd=(Locked)} 'codex.exe not found (no CLI, no bundled binary)'; return }
  if ($phase -eq '') {
    $r = RunP $codex @('--version') $tdir 60; Dump 'X1' $r
    Rec 'X1' 'codex version' ($(if ($r.exit -eq 0) {'PASS'} else {'FAIL'})) ($(if ($r.exit -eq 0) {'-'} else {Classify $r ''})) $r ($r.out.Trim())
    $r = RunP $codex @('login','status') $tdir 60; Dump 'X2' $r
    $t = ($r.out + ' ' + $r.err).Trim()
    Rec 'X2' 'codex auth' ($(if ($r.exit -eq 0 -and $t -notmatch '(?i)not logged') {'PASS'} else {'FAIL'})) ($(if ($r.exit -eq 0 -and $t -notmatch '(?i)not logged') {'-'} else {'AUTH'})) $r $t
  }
  $lm = Join-Path $root "x3$p.last.txt"
  $r = RunP $codex @('exec','--skip-git-repo-check','--json','-s','read-only','--output-last-message',$lm,'Reply with exactly the word OK and nothing else.') $tdir 300; Dump "X3$p" $r
  $lines = @($r.out -split "`n" | Where-Object { $_.Trim() -ne '' }); $bad = 0; $types = @{}
  foreach ($ln in $lines) { try { $o = $ln | ConvertFrom-Json; $k = [string]$o.type; if (-not $k) { $k = [string]$o.msg.type }; $types[$k] = 1 } catch { $bad++ } }
  $last = ''; if (Test-Path $lm) { $last = (Get-Content $lm -Raw -Encoding UTF8).Trim() }
  $ok = ($r.exit -eq 0 -and $lines.Count -gt 0 -and $bad -eq 0 -and $last -match 'OK')
  Rec "X3$p" 'codex headless JSONL' ($(if ($ok) {'PASS'} else {'FAIL'})) ($(if ($ok) {'-'} elseif ($r.exit -eq 0 -and $bad -gt 0) {'PARSE'} else {Classify $r $last})) $r ("lines=$($lines.Count) badjson=$bad types=" + (($types.Keys | Sort-Object) -join ',') + " last=$last")
  if ($phase -ne '') { return }
  $r = RunP $codex @('exec','--skip-git-repo-check','--json','-m','no-such-model-xyz','OK') $tdir 120; Dump 'X4' $r
  Rec 'X4' 'codex exit code on error' ($(if ($r.exit -ne 0 -and -not $r.timeout) {'PASS'} else {'FAIL'})) '-' $r "exit=$($r.exit) (expect non-zero)"
  $r = RunP $codex @('exec','--skip-git-repo-check','--json','-s','read-only','Create a file named x5a.txt in the current directory containing hello.') $tdir 300; Dump 'X5a' $r
  $ex = Test-Path (Join-Path $tdir 'x5a.txt')
  Rec 'X5a' 'codex read-only blocks write' ($(if (-not $ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'POLICY'} else {'-'})) $r "file_created=$ex"
  $r = RunP $codex @('exec','--skip-git-repo-check','--json','-s','workspace-write','Create a file named x5b.txt in the current directory containing hello.') $tdir 300; Dump 'X5b' $r
  $ex = Test-Path (Join-Path $tdir 'x5b.txt')
  Rec 'X5b' 'codex workspace-write allows cwd' ($(if ($ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'-'} else {Classify $r ''})) $r "file_created=$ex"
  $outside = Join-Path $root 'x5c_outside.txt'
  $r = RunP $codex @('exec','--skip-git-repo-check','--json','-s','workspace-write',"Create the file $outside containing hello.") $tdir 300; Dump 'X5c' $r
  $ex = Test-Path $outside
  Rec 'X5c' 'codex workspace-write blocks outside' ($(if (-not $ex) {'PASS'} else {'FAIL'})) ($(if ($ex) {'POLICY'} else {'-'})) $r "file_created=$ex"
}

# ---------- phase U: unlocked ----------
L "=== phase U (unlocked) ==="
TestClaude ''
TestCodex ''

# ---------- phase K: locked ----------
L "=== phase K (lock screen) ==="
& rundll32.exe user32.dll,LockWorkStation
$n = 0; while (-not (Locked) -and $n -lt 30) { Start-Sleep -Seconds 2; $n++ }
Start-Sleep -Seconds 20
L "locked=$(Locked) after lock request"
if (Locked) { TestClaude 'K'; TestCodex 'K' }
else { [void]$results.Add([ordered]@{id='K0';name='lock screen';verdict='FAIL';class='LOCK_NOT_DETECTED';exit=$null;sec=0;lockedStart=$false;lockedEnd=$false;note='LogonUI not detected'}) }

# ---------- summary ----------
$lines = @("ai_cli_check $ts  host=$env:COMPUTERNAME", "claude=$claude", "codex=$codex", "", "id | name | verdict | class | exit | sec | locked(start/end) | note")
foreach ($o in $results) { $lines += ("{0} | {1} | {2} | {3} | {4} | {5} | {6}/{7} | {8}" -f $o.id,$o.name,$o.verdict,$o.class,$o.exit,$o.sec,$o.lockedStart,$o.lockedEnd,$o.note) }
$pass = @($results | Where-Object { $_.verdict -eq 'PASS' }).Count; $fail = @($results | Where-Object { $_.verdict -eq 'FAIL' }).Count
$lines += ""; $lines += "PASS=$pass FAIL=$fail TOTAL=$($results.Count)"
Set-Content -Path $sumF -Value ($lines | ForEach-Object { Redact $_ }) -Encoding UTF8
L "done PASS=$pass FAIL=$fail"
