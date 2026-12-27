@echo off
title LMB-Amigo - GTA VI
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0launcher\lmb-amigo.ps1" -NoPlay -Restore %*
echo.
pause
