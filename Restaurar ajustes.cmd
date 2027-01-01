@echo off
title Darner-Amigo - GTA VI
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0launcher\darner-amigo.ps1" -NoPlay -Restore %*
echo.
pause
