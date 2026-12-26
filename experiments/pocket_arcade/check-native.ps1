[CmdletBinding()]
param([string]$GodotPath='C:\Program Files\Godot\Godot.exe',[switch]$Visual,[string]$Pack='')
$ErrorActionPreference='Stop'
$root = Join-Path $PSScriptRoot 'godot'
$out = (New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot 'review')).FullName
$test = (New-Item -ItemType Directory -Path (Join-Path $out ('native-'+[guid]::NewGuid().ToString('N')))).FullName
$extra = @('--headless')
$flags = @('--guest')
if ($Visual) {
    if (-not $Pack -and -not (Test-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\test-results\pocket-arcade\Skyline.pck'))) {
        & (Join-Path $PSScriptRoot 'bake-skyline.ps1') -GodotPath $GodotPath
    }
    Add-Type -AssemblyName System.Windows.Forms
    $screens = [System.Windows.Forms.Screen]::AllScreens
    $screen = $screens | Where-Object { -not $_.Primary } | Select-Object -First 1
    if (-not $screen) {throw 'Visual tests require a second monitor.'}
    $v = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $pos = '{0},{1}' -f ($screen.WorkingArea.X-$v.X+32),($screen.WorkingArea.Y-$v.Y+50)
    $extra = @('--screen',[array]::IndexOf($screens,$screen),'--position',$pos,'--resolution','1440x900','--windowed')
    $flags += '--visual'
}
if($Pack) {
    $resolved = (Resolve-Path -LiteralPath $Pack).Path
    $extra += @('--main-pack',('"{0}"' -f $resolved))
    # Godot removes --main-pack from the arguments visible to the project.
    $flags += @('--review-pack',('"{0}"' -f $resolved))
}
$previous = @($env:APPDATA,$env:LOCALAPPDATA,$env:POCKET_REVIEW)
try {
    $env:APPDATA=$test
    $env:LOCALAPPDATA=$test
    $env:POCKET_REVIEW=$out
    $working = $root
    if ($Pack -and [IO.Path]::GetExtension($resolved) -eq '.exe') {
        # The checkout must not fill in missing files from an exported game.
        $working = $test
        $arguments = $extra + @('--script',('"{0}"' -f (Join-Path $root 'playtest_check.gd')))
    } else {
        $arguments = $extra + @('--path',('"{0}"' -f $root),'--script',('"{0}"' -f (Join-Path $root 'arcade_check.gd')),'--') + $flags
    }
    $log=Join-Path $test 'run.log'
    $err=Join-Path $test 'err.log'
    $p=Start-Process -FilePath $GodotPath -WorkingDirectory $working -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $log -RedirectStandardError $err
    $processHandle = $p.Handle
    if(-not $p.WaitForExit(300000)) { $p.Kill(); throw "Timeout. Check $err" }
    $messages = [IO.File]::ReadAllText($log)+[IO.File]::ReadAllText($err)
    $messages
    if ($p.ExitCode -ne 0 -or $messages -match 'ERROR:' -or $messages -notmatch 'verification passed') { throw "Native check failed. Exit $($p.ExitCode). See $test" }
} finally {
    $env:APPDATA,$env:LOCALAPPDATA,$env:POCKET_REVIEW=$previous
}
