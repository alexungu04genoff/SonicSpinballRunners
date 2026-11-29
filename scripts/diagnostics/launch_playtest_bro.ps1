[CmdletBinding()]
param(
    [string]$ActPath, [string]$Folder, [string]$ReportPath,
    [ValidateRange(1, 2147483647)][int]$Attempts = 1,
    [ValidateRange(1, 2147483647)][int]$Seconds = 90,
    [int]$Seed = 18, [string]$Theme = 'green_hill', [string]$Character = 'sonic',
    [switch]$Headless, [string]$GodotPath = "$env:ProgramFiles\Godot\Godot.exe"
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    $GodotPath = (Get-Command godot4.exe, godot.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    if (-not $GodotPath) { throw 'Godot 4 was not found. Pass its executable with -GodotPath.' }
}
function Get-GamePath([string]$Path) {
    if ($Path -match '^(res|user)://') { return $Path }
    if (-not [IO.Path]::IsPathRooted($Path)) { $Path = Join-Path $project $Path }
    return [IO.Path]::GetFullPath($Path)
}
$arguments = @('--path', '.')
if ($Headless) {
    $arguments += @('--headless', '--single-threaded-scene', '--fixed-fps', '120')
} else {
    Add-Type -AssemblyName System.Windows.Forms
    $screens = [System.Windows.Forms.Screen]::AllScreens
    $display = $screens | Where-Object { -not $_.Primary } | Select-Object -First 1
    if (-not $display) { $display = [System.Windows.Forms.Screen]::PrimaryScreen }
    $desktop = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $position = '{0},{1}' -f ($display.WorkingArea.Left - $desktop.Left + 20), ($display.WorkingArea.Top - $desktop.Top + 40)
    $arguments += @('--screen', [array]::IndexOf($screens, $display), '--position', $position, '--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan')
}
$arguments += @('res://scenes/playtest_bro.tscn', '--', "--attempts=$Attempts", "--seconds=$Seconds", "--seed=$Seed", "--theme=$Theme", "--character=$Character")
if ($ActPath) { $arguments += @('--act', ('"{0}"' -f (Get-GamePath $ActPath))) }
if ($Folder) { $arguments += @('--folder', ('"{0}"' -f (Get-GamePath $Folder))) }
if ($ReportPath) { $arguments += ('"--report={0}"' -f (Get-GamePath $ReportPath)) }
$start = @{ FilePath = $GodotPath; WorkingDirectory = $project; ArgumentList = $arguments; Wait = $true; PassThru = $true }
if ($Headless) { $start.WindowStyle = 'Hidden' }
$process = Start-Process @start
exit $process.ExitCode
