@echo off
rem Double-click this file. It runs setup.ps1 from the same folder.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
echo.
pause
