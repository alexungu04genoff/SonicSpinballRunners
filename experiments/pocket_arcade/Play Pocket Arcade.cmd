@echo off
setlocal
cd /d "%~dp0"
rem The packaged copy runs without an editor. The checkout uses its isolated project.
if exist "Pocket Arcade.exe" (
    set "POCKET_ENGINE=%~dp0Pocket Arcade.exe"
    set "POCKET_PROJECT="
) else (
    set "POCKET_ENGINE=C:\Program Files\Godot\Godot.exe"
    set "POCKET_PROJECT=%~dp0godot"
)
if not exist "%POCKET_ENGINE%" (
    echo Godot is required to run the workshop. The standalone playtest runs directly from Bumper Shot.exe.
    pause
    exit /b 1
)
if defined POCKET_PROJECT if not "%POCKET_SKYLINE%"=="1" if not exist "..\..\test-results\pocket-arcade\Skyline.pck" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0bake-skyline.ps1"
    if errorlevel 1 echo Scenery unavailable. Starting with the plain table.
)
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.Windows.Forms; $screens=[System.Windows.Forms.Screen]::AllScreens; $screen=$screens | Where-Object { -not $_.Primary } | Select-Object -First 1; $options=@('--windowed'); if ($screen) { $desktop=[System.Windows.Forms.SystemInformation]::VirtualScreen; $xy='{0},{1}' -f ($screen.WorkingArea.X-$desktop.X+32),($screen.WorkingArea.Y-$desktop.Y+48); $options+=@('--screen',[array]::IndexOf($screens,$screen),'--position',$xy) }; if ($env:POCKET_PROJECT) { $options+=@('--path',([char]34+$env:POCKET_PROJECT+[char]34)) }; if ($env:POCKET_SMOKE -eq '1') { $options+=@('--headless','--quit-after','6') }; if ($env:POCKET_PROJECT -and $env:POCKET_SKYLINE -eq '1') { $options+=@('--minimized','--','--guest','--skyline') } else { $options+=@('--','--guest') }; Start-Process -FilePath $env:POCKET_ENGINE -WorkingDirectory (Get-Location).Path -ArgumentList $options"
if errorlevel 1 pause
