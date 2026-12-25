@echo off
rem Check Claude Code VS Code extension and install the official Claude Code CLI (user approved 12/25)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ai_claude_code.ps1"
timeout /t 8
