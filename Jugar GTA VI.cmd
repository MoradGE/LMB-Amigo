@echo off
title Darner-Amigo - GTA VI
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0launcher\darner-amigo.ps1" %*
if errorlevel 1 (
  echo.
  echo Algo fallo: lee el mensaje de arriba.
  pause
)
