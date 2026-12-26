[CmdletBinding()]
param(
    [string]$Godot = 'C:\Program Files\Godot\Godot.exe',
    [string[]]$Mechanic = @()
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..\..')).Path
$output = Join-Path $root 'experiments\dreamcast_mechanics\review\godot'
New-Item -ItemType Directory -Force -Path $output | Out-Null
if (-not (Test-Path -LiteralPath $Godot)) { $Godot = (Get-Command godot -CommandType Application).Source }

# The initial window must start on the secondary display. Godot will check its own layout too.
Add-Type -AssemblyName System.Windows.Forms
$screens = [System.Windows.Forms.Screen]::AllScreens
$display = $screens | Where-Object { -not $_.Primary } | Select-Object -First 1
if (-not $display) { throw 'Connect a secondary display for the graphical capture pass.' }
$desktop = [System.Windows.Forms.SystemInformation]::VirtualScreen
$xy = '{0},{1}' -f ($display.WorkingArea.Left - $desktop.Left + 36), ($display.WorkingArea.Top - $desktop.Top + 48)
$index = [array]::IndexOf($screens,$display)
$log = Join-Path $output 'capture.log'
node (Join-Path $PSScriptRoot 'poses.mjs') @Mechanic
if ($LASTEXITCODE) { throw 'Could not sample workshop poses.' }
$arguments = @('--path', '.', '--screen', $index, '--position', $xy, '--resolution', '480x310',
    '--windowed', '--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan', '--max-fps','45',
    '--log-file', ('"{0}"' -f $log), '--script', 'res://experiments/dreamcast_mechanics/godot/studio.gd')
$before = $env:APPDATA
try {
    $env:APPDATA = $output
    $process = Start-Process -FilePath $Godot -WindowStyle Hidden -WorkingDirectory $root -ArgumentList $arguments -PassThru
} finally {
    $env:APPDATA = $before
}
if (-not $process.HasExited) { $process.PriorityClass = 'BelowNormal' }
if (-not $process.WaitForExit(360000)) {
    $process.Kill()
    throw 'Capture timed out. Check review/godot/capture.log.'
}
Get-Content -LiteralPath $log
if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:' -Quiet)) {
    throw 'Godot capture failed. Check review/godot/capture.log.'
}
