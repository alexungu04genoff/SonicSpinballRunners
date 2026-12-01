@echo off
start "" "%~dp0Sonic Spinball Runners.exe" --rendering-method gl_compatibility --rendering-driver opengl3 %* -- --graphics-profile=low
