[CmdletBinding()]
param(
    [string]$GodotPath,
    [ValidateSet('Forward', 'Mobile', 'Angle')]
    [string]$Renderer = 'Forward',
    [ValidateSet('auto', 'd3d12', 'vulkan')]
    [string]$RenderingDriver = 'auto',
    [int]$Screen = -1,
    # The shared theme registry in the Lab resolves installed stage IDs.
    [ValidatePattern('^[a-z][a-z0-9_]*$')]
    [string]$Theme = 'green_hill',
    [string]$Act = 'res://data/acts/Experiments/atmosphere_review.tres'
)

$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
if (-not $GodotPath) {
    $candidates = @(
        (Join-Path $env:USERPROFILE 'Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'),
        (Join-Path $env:USERPROFILE 'Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'),
        (Join-Path $env:ProgramFiles 'Godot\Godot.exe'),
        (Join-Path $repoRoot 'test-results\performance-pass2\engine\Godot_console.exe')
    )
    foreach ($name in @('godot4.exe', 'godot.exe', 'godot')) {
        $command = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) { $candidates += $command.Source }
    }
    $GodotPath = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if (-not $GodotPath -or -not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    throw 'Godot was not found. Use -GodotPath with the full path to your Godot 4 executable.'
}
$method = @{ Forward = 'forward_plus'; Mobile = 'mobile'; Angle = 'gl_compatibility' }[$Renderer]
$driver = if ($Renderer -eq 'Angle') { 'opengl3_angle' }
    elseif ($RenderingDriver -ne 'auto') { $RenderingDriver }
    elseif ($Renderer -eq 'Forward') { 'd3d12' }
    else { 'vulkan' }
# Choose the display before Godot creates its first window.
Add-Type -AssemblyName System.Windows.Forms
$screens = [System.Windows.Forms.Screen]::AllScreens
if ($Screen -eq -1) {
    $Screen = 0
    for ($index = 0; $index -lt $screens.Count; $index++) {
        if (-not $screens[$index].Primary) { $Screen = $index; break }
    }
}
if ($Screen -lt 0 -or $Screen -ge $screens.Count) { throw 'Screen must identify an available display.' }
$logDirectory = Join-Path $repoRoot '.godot'
New-Item -ItemType Directory -Force -Path $logDirectory | Out-Null
$arguments = @('--path', $repoRoot, '--screen', [string]$Screen, '--rendering-method', $method, '--rendering-driver', $driver,
    '--log-file', (Join-Path $logDirectory "lighting-lab-$Renderer.log"),
    'res://experiments/lighting_lab/lighting_lab.tscn', '--', "--theme=$Theme", '--act', $Act)
Write-Host "Lighting Lab - Atmosphere: $Renderer / $driver / $Theme. Left drag rotates. Right or middle drag pans. Wheel zooms. F6 toggles controls."
# Keep the Lab window independent of any console window.
$start = New-Object System.Diagnostics.ProcessStartInfo
$start.FileName = $GodotPath
$start.Arguments = ($arguments | ForEach-Object { '"{0}"' -f $_ }) -join ' '
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$process = [System.Diagnostics.Process]::Start($start)
try {
    $process.WaitForExit()
    $exitCode = $process.ExitCode
} finally {
    $process.Dispose()
}
if ($exitCode -eq -1073741510) {
    Write-Host 'Lighting Lab was interrupted by Windows console control.'
    return
}
if ($exitCode -ne 0) { throw "Lighting Lab exited with code $exitCode. See .godot\lighting-lab-$Renderer.log." }
