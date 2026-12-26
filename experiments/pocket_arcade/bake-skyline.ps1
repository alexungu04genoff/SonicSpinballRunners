[CmdletBinding()]
param(
    [string]$GodotPath = 'C:\Program Files\Godot\Godot.exe',
    [string]$OutputPath
)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
if (-not $OutputPath) { $OutputPath = Join-Path $root 'test-results\pocket-arcade' }
$out = (New-Item -ItemType Directory -Force -Path $OutputPath).FullName
$work = (New-Item -ItemType Directory -Path (Join-Path $out ('skyline-' + [guid]::NewGuid().ToString('N')))).FullName
$previous = @($env:APPDATA, $env:LOCALAPPDATA)
function Invoke-SceneryStep([string]$Step, [string]$Flags) {
    $log = Join-Path $work "$Step.log"
    $err = Join-Path $work "$Step.err"
    $process = Start-Process -FilePath $GodotPath -WindowStyle Hidden -WorkingDirectory $root -Wait -PassThru `
        -ArgumentList ('--headless --path "{0}" {1}' -f $root, $Flags) -RedirectStandardOutput $log -RedirectStandardError $err
    $messages = [IO.File]::ReadAllText($log) + [IO.File]::ReadAllText($err)
    if ($process.ExitCode -ne 0 -or $messages -match 'ERROR:' -or ($Step -eq 'bake' -and $messages -notmatch 'Skyline ready')) {
        throw "Skyline $Step failed. See $work"
    }
    Write-Output $messages.Trim()
}

try {
    $env:APPDATA = $work
    $env:LOCALAPPDATA = $work
    Write-Output 'Preparing the 16 Bumper Shot backgrounds. This can take a few minutes.'
    if (-not (Test-Path -LiteralPath (Join-Path $root '.godot\global_script_class_cache.cfg'))) {
        Invoke-SceneryStep 'import' '--import'
    }
    Invoke-SceneryStep 'bake' ('--script res://experiments/skyline_cruiser/bake_boards.gd -- --skyline-output "{0}"' -f $out)
} finally {
    $env:APPDATA, $env:LOCALAPPDATA = $previous
}
