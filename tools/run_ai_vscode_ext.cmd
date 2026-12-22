@echo off
rem Install Claude Code and Codex VS Code extensions (user approved 12/23)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ai_vscode_ext.ps1"
timeout /t 5
