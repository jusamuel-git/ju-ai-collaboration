# 12/25 사용자 지시: VS Code 의 Claude Code 확인·설치. 확장 상태 진단 → (없으면) 확장 재설치 → 터미널용 claude CLI(공식 native 설치) → 확인.
# 로그인은 사용자. 비밀 값 기록 없음.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ws  = 'C:\MyData\MyDev\workspace'
$log = Join-Path $ws ("ai_claude_code_{0}.log" -f $env:COMPUTERNAME)
$enc = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($log, '', $enc)
function Log([string]$t) { Write-Host $t; [IO.File]::AppendAllText($log, $t + "`r`n", $enc) }
Log ("CLAUDE-CODE " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))

Log '===== 1. VS Code 확장 상태 ====='
Log ("  VS Code " + @(cmd /c "code --version 2>&1")[0] + ", 실행 중 Code.exe " + @(Get-Process -Name Code -ErrorAction SilentlyContinue).Count + "개")
$list = @(cmd /c "code --list-extensions --show-versions 2>nul")
Log ("  등록된 AI 확장: " + (($list | Where-Object { $_ -match 'anthropic|openai' }) -join ', '))
$extDir = Join-Path $env:USERPROFILE '.vscode\extensions'
Log ("  확장 폴더: " + ((Get-ChildItem $extDir -Directory -Filter 'anthropic.claude-code*' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' (' + $_.LastWriteTime.ToString('MM-dd HH:mm') + ')' }) -join ', '))
$prof = Join-Path $env:APPDATA 'Code\User\profiles'
Log ("  VS Code 프로필 폴더: " + $(if (Test-Path $prof) { ((Get-ChildItem $prof -Directory | ForEach-Object { $_.Name }) -join ', ') } else { '없음(기본 프로필만)' }))
$stor = Join-Path $env:APPDATA 'Code\User\globalStorage\storage.json'
if (Test-Path $stor) { $j = Get-Content -Raw $stor; Log ("  비활성 확장 기록에 claude-code: " + $(if ($j -match 'anthropic\.claude-code' -and $j -match 'disabled') { '확인 필요(disabled 항목 있음)' } else { '없음' })) }
$cc = ($list | Where-Object { $_ -match '^anthropic\.claude-code@' })
if (-not $cc) {
    Log '> code --install-extension anthropic.claude-code --force'
    @(cmd /c "code --install-extension anthropic.claude-code --force 2>&1") | Where-Object { $_ -notmatch 'DeprecationWarning|trace-deprecation' } | ForEach-Object { Log ('  ' + $_) }
    Log ("  재확인: " + ((@(cmd /c "code --list-extensions --show-versions 2>nul") | Where-Object { $_ -match 'anthropic' }) -join ', '))
} else { Log "  확장은 설치되어 있음 ($cc) → VS Code 창 다시 불러오기 필요할 수 있음" }

Log ''; Log '===== 2. 터미널용 claude CLI (공식 native 설치) ====='
$bin = Join-Path $env:USERPROFILE '.local\bin'
$exe = Join-Path $bin 'claude.exe'
if (Test-Path $exe) { Log "  이미 있음: $exe" }
else {
    Log '> irm https://claude.ai/install.ps1 | iex'
    try {
        $script = Invoke-RestMethod -Uri 'https://claude.ai/install.ps1' -UseBasicParsing
        $out = & ([scriptblock]::Create($script)) *>&1
        $out | ForEach-Object { Log ('  ' + $_) }
    } catch { Log ('  설치 실패: ' + $_.Exception.Message) }
}
Log ("  claude.exe " + $(if (Test-Path $exe) { '있음 ' + (Get-Item $exe).Length + ' B' } else { '!! 없음' }))
$up = [Environment]::GetEnvironmentVariable('Path', 'User')
if ((Test-Path $exe) -and (($up -split ';') -notcontains $bin)) {
    [Environment]::SetEnvironmentVariable('Path', ($up.TrimEnd(';') + ';' + $bin), 'User')
    Log "  사용자 PATH 에 $bin 추가 (설치 프로그램이 추가하지 않음)"
} else { Log ("  사용자 PATH 에 .local\bin " + $(if (($up -split ';') -contains $bin) { '있음' } else { '없음' })) }
if (Test-Path $exe) {
    Log ("  claude --version: " + @(& $exe --version 2>&1)[0])
}
Log 'CLAUDE-CODE-DONE'
