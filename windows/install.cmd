@echo off
setlocal
set "SRC=%~dp0"
set "DEST=%LOCALAPPDATA%\EZ Organizer"
if "%LOCALAPPDATA%"=="" set "DEST=%USERPROFILE%\AppData\Local\EZ Organizer"
if not exist "%DEST%" mkdir "%DEST%"
xcopy "%SRC%*" "%DEST%\" /E /I /Y /Q /H >nul
if errorlevel 4 (
  echo Could not install EZ Organizer.
  pause
  exit /b 1
)
del /q "%DEST%\install.cmd" >nul 2>&1
cscript //nologo "%DEST%\shortcut.vbs" >nul 2>&1
start "" "%DEST%\launch.cmd"
exit /b 0
