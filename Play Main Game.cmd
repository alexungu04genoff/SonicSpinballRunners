@echo off
setlocal
call "%~dp0Play Prototype.cmd" -Screen 0 -Position "16,36" %*
exit /b %errorlevel%
