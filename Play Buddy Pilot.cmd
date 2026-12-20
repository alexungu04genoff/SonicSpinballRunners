@echo off
setlocal
if not defined LOCALAPPDATA exit /b 1
set "SSR_BUDDY_PILOT=%LOCALAPPDATA%\Sonic Spinball Runners\Buddy Pilot"
if not exist "%SSR_BUDDY_PILOT%\" mkdir "%SSR_BUDDY_PILOT%"
if not exist "%SSR_BUDDY_PILOT%\" exit /b 1
set "APPDATA=%SSR_BUDDY_PILOT%"
set "LOCALAPPDATA=%SSR_BUDDY_PILOT%"
echo Buddy Pilot - 100 Buddies, Boards 1-30, separate progress.
echo Clear the first Act to try a new Buddy.
call "%~dp0Play Prototype.cmd" -Screen 0 %*
exit /b %errorlevel%
