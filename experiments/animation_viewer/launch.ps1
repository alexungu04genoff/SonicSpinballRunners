[CmdletBinding()]
param([switch]$Windowed, [switch]$MenuIdle, [string]$GodotPath = "$env:ProgramFiles\Godot\Godot.exe")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    $GodotPath = (Get-Command godot -CommandType Application -ErrorAction Stop).Source
}

# Choose the secondary display before Godot creates its first window.
Add-Type -AssemblyName System.Windows.Forms
$screens = [System.Windows.Forms.Screen]::AllScreens
$display = $screens | Where-Object { -not $_.Primary } | Select-Object -First 1
if (-not $display) { $display = [System.Windows.Forms.Screen]::PrimaryScreen }
$arguments = @('--path', '.', '--screen', [array]::IndexOf($screens, $display))
if ($Windowed) {
    $desktop = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $position = '{0},{1}' -f ($display.WorkingArea.Left - $desktop.Left + 16), ($display.WorkingArea.Top - $desktop.Top + 36)
    $arguments += @('--position', $position)
} else {
    $arguments += '--fullscreen'
}
if (-not (Test-Path -LiteralPath (Join-Path $root '.godot\global_script_class_cache.cfg'))) {
    & $GodotPath --headless --path $root --import | Out-Null
    if ($LASTEXITCODE) { exit $LASTEXITCODE }
}
$arguments += @('--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan',
    '--log-file', ".godot/animation-viewer-$PID.log", 'res://experiments/animation_viewer/viewer.tscn')
if ($MenuIdle) { $arguments += @('--', '--menu-idle') }
Start-Process -FilePath $GodotPath -WorkingDirectory $root -ArgumentList $arguments
