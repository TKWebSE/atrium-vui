@echo off
setlocal
powershell.exe -NoLogo -NoProfile -STA -File "%~dp0Start-Pet.ps1" %*
if errorlevel 1 pause
