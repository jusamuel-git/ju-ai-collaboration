# 12/23 사용자 지시: 실행 중인 VS Code 에 Claude Code·Codex 확장 설치 (공식 ID). 로그인은 사용자.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ws  = 'C:\MyData\MyDev\workspace'
$log = Join-Path $ws ("ai_vscode_ext_{0}.log" -f $env:COMPUTERNAME)
$enc = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($log, '', $enc)
function Log([string]$t) { Write-Host $t; [IO.File]::AppendAllText($log, $t + "`r`n", $enc) }
Log ("VSCODE-EXT " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Log ("  VS Code " + @(cmd /c "code --version 2>&1")[0])
Log ("  설치 전 확장 수 " + @(cmd /c "code --list-extensions 2>nul").Count)
foreach ($id in 'anthropic.claude-code', 'openai.chatgpt') {
    Log "> code --install-extension $id"
    $o = @(cmd /c "code --install-extension $id 2>&1"); $c = $LASTEXITCODE
    $o | ForEach-Object { Log ('  ' + $_) }
    Log "  (exit $c)"
}
Log '  설치 후 (AI 관련):'
@(cmd /c "code --list-extensions --show-versions 2>nul") | Where-Object { $_ -match 'anthropic|openai' } | ForEach-Object { Log ('    ' + $_) }
Log 'VSCODE-EXT-DONE'
