@echo off
setlocal
pushd "%~dp0"
python -B -u tools\mac_and_cheese\build.py %*
set "result=%ERRORLEVEL%"
popd
if not "%result%"=="0" echo Build failed. See the logs under test-results\mac-and-cheese.
if "%~1"=="" pause
exit /b %result%
