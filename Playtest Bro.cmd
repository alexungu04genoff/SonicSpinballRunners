@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\diagnostics\launch_playtest_bro.ps1" %*
exit /b %errorlevel%
