@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0experiments\animation_viewer\launch.ps1" %*
if errorlevel 1 pause
