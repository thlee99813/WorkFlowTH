@echo off
setlocal DisableDelayedExpansion
set "WORKFLOWTH_TARGET=%~1"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1"
set "result=%errorlevel%"
if not defined WORKFLOWTH_TARGET pause
exit /b %result%
