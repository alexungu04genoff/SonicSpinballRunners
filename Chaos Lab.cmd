@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0experiments\visual_lab\chaos\launch.ps1" %*
if errorlevel 1 pause
