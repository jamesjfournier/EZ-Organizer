@echo off
setlocal
cd /d "%~dp0"
chcp 65001 >nul
cscript //nologo "%~dp0shortcut.vbs" >nul 2>&1
set "PATH=%~dp0runtime\bin;%PATH%"
set "EZ_SQLITE=%~dp0runtime\bin\sqlite3.exe"
title EZ Organizer
"%~dp0runtime\bin\ruby.exe" -EUTF-8:UTF-8 "%~dp0ez"
if errorlevel 1 (
  echo.
  echo EZ Organizer stopped.
  pause
)
