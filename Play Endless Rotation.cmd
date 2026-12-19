@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\endless\launch.ps1" -ActRotation %*
if errorlevel 1 pause
