@echo off
rem Self-elevate: re-launch this script as administrator if not already elevated.
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator rights...
    powershell.exe -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo Elevated. Registering scheduled task (pwsh 7)...
"C:\Program Files\PowerShell\7\pwsh.exe" -NoProfile -ExecutionPolicy Bypass -File "E:\~Sayori~Sleeping~\vtuber-monitor\register-task.ps1"
echo.
echo Done. You can close this window.
pause
