[CmdletBinding()]
param(
    [string]$Godot = 'C:\Program Files\Godot\Godot.exe',
    [ValidateRange(1,64)][int]$Batch = 64,
    [ValidateRange(0,367)][int]$From = 0,
    [ValidateRange(1,368)][int]$Count = 368,
    [switch]$Check
)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))
$scratch = Join-Path $PSScriptRoot 'scratch'
New-Item -ItemType Directory -Force -Path $scratch | Out-Null
$log = Join-Path $scratch 'pass.log'
function Start-AlbumBatch([int]$First,[int]$Frames) {
$arguments = @('--path','.', '--script','res://experiments/dreamcast_surface/review/roster/studio.gd',
    '--log-file',('"{0}"' -f $log), '--audio-driver','Dummy')
if ($Check) {
    $arguments += @('--headless','--check-only')
} else {
    Add-Type -AssemblyName System.Windows.Forms
    $screens = [System.Windows.Forms.Screen]::AllScreens
    $screen = $screens | Where-Object { -not $_.Primary } | Select-Object -First 1
    if (-not $screen) { throw 'Connect the secondary monitor before capturing.' }
    $desktop = [System.Windows.Forms.SystemInformation]::VirtualScreen
    $point = '{0},{1}' -f ($screen.WorkingArea.Left-$desktop.Left+40), ($screen.WorkingArea.Top-$desktop.Top+60)
    $arguments += @('--screen',[array]::IndexOf($screens,$screen),'--position',$point,
        '--resolution','400x300','--windowed','--rendering-method','forward_plus',
        '--rendering-driver','vulkan','--max-fps','30','--quit-after','900','--')
    $arguments += @("--from=$First","--count=$Frames")
}
$saved = $env:APPDATA
try {
    $env:APPDATA = $scratch
    $process = Start-Process -FilePath $Godot -WorkingDirectory $root -ArgumentList $arguments -WindowStyle Hidden -PassThru
} finally {
    $env:APPDATA = $saved
}
if (-not $process.HasExited) { $process.PriorityClass = 'BelowNormal' }
if (-not $process.WaitForExit(180000)) {
    $process.Kill()
    throw "Render timed out. Check $log"
}
Get-Content -LiteralPath $log
if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:' -Quiet) -or
    (-not $Check -and -not (Select-String -LiteralPath $log -Pattern 'ROSTER_COMPLETE' -Quiet))) {
    throw "Godot capture failed. Check $log"
}
}
if ($Check) { Start-AlbumBatch 0 1; return }
node (Join-Path $PSScriptRoot 'poses.mjs')
if ($LASTEXITCODE) { throw 'Pose preparation failed.' }
$limit = [Math]::Min(368,$Count + $From)
for ($i = $From; $i -lt $limit; $i += $Batch) {
    Start-AlbumBatch $i ([Math]::Min($Batch,$limit - $i))
}
if ($limit -eq 368 -and $From -eq 0) {
    node (Join-Path $PSScriptRoot 'verify.mjs') $Batch
    if ($LASTEXITCODE) { throw 'Album verification failed.' }
}
