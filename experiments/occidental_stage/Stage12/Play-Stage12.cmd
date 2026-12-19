@echo off
setlocal
cd /d "%~dp0"
if not exist "wool.bin" if exist "..\Restore-Motion.ps1" (
    powershell.exe -NoProfile -File "..\Restore-Motion.ps1" -Stage Stage12
    if errorlevel 1 exit /b 1
)
set "ENGINE=..\Gore01\engine\Godot_v4.8-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
set "APPDATA=%CD%\.user"
set "LOCALAPPDATA=%APPDATA%"
"%ENGINE%" --path . --audio-driver Dummy --windowed --resolution 1280x720 --log-file play.log
if errorlevel 1 pause
