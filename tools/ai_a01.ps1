# A01~A02 조사 (12/23, 읽기만): Claude Code·Codex 연계 환경, 개발 도구, Git 저장소·브랜치, 서비스 상태.
# 설치·제품 소스·DB·main 변경 없음. 비밀 값(키·토큰)은 있음/없음만 기록.
$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ws  = 'C:\MyData\MyDev\workspace'
$log = Join-Path $ws ("ai_a01_{0}.log" -f $env:COMPUTERNAME)
$enc = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($log, '', $enc)
function Log([string]$t) { Write-Host $t; [IO.File]::AppendAllText($log, $t + "`r`n", $enc) }
function First([string]$cmd) { $o = @(cmd /c "$cmd 2>&1"); if ($o.Count) { return ($o[0] -as [string]).Trim() } else { return '' } }
function Tool([string]$name, [string]$verCmd) {
    $w = @(cmd /c "where $name 2>nul")
    if ($w.Count) { Log ("  {0,-12} {1} | {2}" -f $name, (First $verCmd), $w[0]) } else { Log ("  {0,-12} 없음" -f $name) }
}
function Has([string]$label, [bool]$v) { Log ("  {0}: {1}" -f $label, $(if ($v) { '있음' } else { '없음' })) }
Log ("A01 " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + " " + $env:COMPUTERNAME + " " + (Get-CimInstance Win32_OperatingSystem).Caption + " " + [Environment]::OSVersion.Version)
$h = $env:USERPROFILE

Log ''; Log '===== 1. Claude Code ====='
Tool 'claude' 'claude --version'
Has '~\.claude 폴더' (Test-Path (Join-Path $h '.claude'))
Has '~\.claude.json' (Test-Path (Join-Path $h '.claude.json'))
Has '~\.claude\.credentials.json (로그인 흔적, 내용 안 읽음)' (Test-Path (Join-Path $h '.claude\.credentials.json'))
Has '환경변수 ANTHROPIC_API_KEY' ([bool]$env:ANTHROPIC_API_KEY)
$npmg = @(cmd /c "npm ls -g --depth=0 2>nul")
Log ("  npm 전역: " + (($npmg | Select-Object -Skip 1 | ForEach-Object { $_.Trim(' ', '+', '-', '`', '|') }) -join ', '))
Has 'workspace\juprovider\CLAUDE.md' (Test-Path (Join-Path $ws 'juprovider\CLAUDE.md'))
Has 'workspace\juproject\CLAUDE.md' (Test-Path (Join-Path $ws 'juproject\CLAUDE.md'))

Log ''; Log '===== 2. Codex / GitHub 연계 ====='
Tool 'codex' 'codex --version'
Has '~\.codex 폴더' (Test-Path (Join-Path $h '.codex'))
Has '~\.codex\auth.json (로그인 흔적, 내용 안 읽음)' (Test-Path (Join-Path $h '.codex\auth.json'))
Has '환경변수 OPENAI_API_KEY' ([bool]$env:OPENAI_API_KEY)
Tool 'gh' 'gh --version'
if (@(cmd /c "where gh 2>nul").Count) { Log ("  gh auth: " + ((@(cmd /c "gh auth status 2>&1") | Where-Object { $_ -match 'Logged in|not logged|account' } | ForEach-Object { $_.Trim() }) -join ' / ')) }
Tool 'wsl' 'wsl --status'
Tool 'code' 'code --version'
if (@(cmd /c "where code 2>nul").Count) { Log ("  VS Code 확장(AI 관련): " + ((@(cmd /c "code --list-extensions 2>nul") | Where-Object { $_ -match 'copilot|openai|chatgpt|codex|claude|anthropic' }) -join ', ')) }
Has '~\.copilot 폴더' (Test-Path (Join-Path $h '.copilot'))

Log ''; Log '===== 3. 개발 도구 ====='
Tool 'git' 'git --version'
Log ("  git 사용자: name " + $(if (First 'git config --global user.name') { '설정됨' } else { '없음' }) + ", credential.helper=" + (First 'git config --global credential.helper') + ", core.autocrlf=" + (First 'git config --global core.autocrlf'))
Tool 'java' 'java -version'
Tool 'mvn' 'mvn -v'
Tool 'node' 'node --version'
Tool 'npm' 'npm --version'
Tool 'dotnet' 'dotnet --version'
Log ("  dotnet SDK: " + ((@(cmd /c "dotnet --list-sdks 2>nul") | ForEach-Object { ($_ -split ' ')[0] }) -join ', '))
Tool 'python' 'python --version'
Tool 'pwsh' 'pwsh --version'
Log ("  Windows PowerShell " + $PSVersionTable.PSVersion)
Tool 'mysql' 'mysql --version'
Tool 'winget' 'winget --version'
Log ("  JAVA_HOME " + $(if ($env:JAVA_HOME) { $env:JAVA_HOME } else { '없음' }) + ", JU_TOMCAT_HOME(사용자) " + [Environment]::GetEnvironmentVariable('JU_TOMCAT_HOME', 'User'))
Log ("  Tomcat: " + ((Get-ChildItem 'C:\MyData\MyTool\tomcat' -Directory | ForEach-Object { $_.Name }) -join ', '))

Log ''; Log '===== 4. 서비스·서버 ====='
foreach ($s in @(Get-Service | Where-Object { $_.Name -match 'jenkins|mariadb|mysql|tomcat|redis' })) { Log ("  서비스 {0} ({1}): {2}, 시작 {3}" -f $s.Name, $s.DisplayName, $s.Status, $s.StartType) }
foreach ($u in 'http://localhost:8081/juprovider/api/health', 'http://localhost:8080/login') { try { $r = Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 $u; Log "  $u → $([int]$r.StatusCode)" } catch { Log "  $u → 응답 없음" } }
Log ("  catalina java 프로세스: " + @(Get-CimInstance Win32_Process -Filter "Name='java.exe'" | Where-Object { $_.CommandLine -match 'catalina' }).Count)
Log ("  마지막 부팅: " + (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('yyyy-MM-dd HH:mm'))

Log ''; Log '===== 5. Git 저장소 ====='
$repos = @(Get-ChildItem $ws -Directory | Where-Object { Test-Path (Join-Path $_.FullName '.git') } | ForEach-Object { $_.FullName })
$repos += @(Get-ChildItem 'C:\MyData\MyDev' -Directory -Recurse -Depth 2 -Filter 'ju-ai-collaboration' | ForEach-Object { $_.FullName })
foreach ($r in ($repos | Select-Object -Unique)) {
    Log ("--- $r")
    cmd /c "git -C `"$r`" fetch -q --all 2>&1" | Out-Null
    $br = First "git -C `"$r`" rev-parse --abbrev-ref HEAD"
    Log ("  현재 " + $br + " @ " + (First "git -C `"$r`" log -1 --format=%h_%ad_%s --date=short") + " | upstream " + (First "git -C `"$r`" rev-parse --abbrev-ref @{u}") + " ahead/behind " + (First "git -C `"$r`" rev-list --left-right --count HEAD...@{u}"))
    Log ("  remote: " + ((@(cmd /c "git -C `"$r`" remote -v 2>nul") | Where-Object { $_ -match 'fetch' } | ForEach-Object { ($_ -replace '://[^@/]+@', '://***@') }) -join ' | '))
    $st = @(cmd /c "git -C `"$r`" status --porcelain 2>nul")
    Log ("  미커밋 " + $st.Count + "건: " + (($st | Select-Object -First 8) -join ' | '))
    Log ("  stash " + @(cmd /c "git -C `"$r`" stash list 2>nul").Count + "건 (삭제 안 함)")
    Log '  로컬 브랜치 (이름 HEAD upstream 상태):'
    @(cmd /c "git -C `"$r`" for-each-ref --format=""%(refname:short) %(objectname:short) %(upstream:short) %(upstream:track)"" refs/heads 2>nul") | ForEach-Object { Log "    $_" }
    Log ("  원격 브랜치: " + ((@(cmd /c "git -C `"$r`" for-each-ref --format=""%(refname:short)=%(objectname:short)"" refs/remotes 2>nul")) -join ', '))
}

Log ''; Log '===== 6. 복원 기준 feature/c6-stabilize ====='
$jp = Join-Path $ws 'juprovider'
$l = First "git -C `"$jp`" rev-parse --short refs/heads/feature/c6-stabilize"
$o = First "git -C `"$jp`" rev-parse --short refs/remotes/origin/feature/c6-stabilize"
Log "  로컬 $l / origin $o (기대 f2e6d91)"
Log ("  main " + (First "git -C `"$jp`" rev-parse --short main") + " / origin/main " + (First "git -C `"$jp`" rev-parse --short origin/main"))
Log ("  f2e6d91 계보(← 69433f9 ← 4409ade ← 01d1775 ← f915996 ← 2fe4dca ← 4915759): " + ((@(cmd /c "git -C `"$jp`" log --format=%h -n 8 f2e6d91 2>nul")) -join ' '))
& git -C $jp merge-base --is-ancestor origin/main f2e6d91 2>$null; $anc = $LASTEXITCODE
Log ("  origin/main 이 f2e6d91 의 조상: " + $(if ($anc -eq 0) { '예 (ff 가능)' } else { "아니오 (exit $anc)" }))
Log ("  작업 트리와 f2e6d91 차이 파일 수: " + @(cmd /c "git -C `"$jp`" diff --name-only f2e6d91 2>nul").Count + " (미커밋 포함)")
Log ("  desktop\app\config: " + ((Get-ChildItem (Join-Path $jp 'desktop\app\config') -File | ForEach-Object { $_.Name }) -join ', ') + " (내용 안 읽음)")
Log 'A01-DONE'
