[CmdletBinding()]
param(
    [string]$Godot = 'C:\Program Files\Godot\Godot.exe',
    [switch]$Audit
)

$ErrorActionPreference = 'Stop'
$workshop = Split-Path -Parent $PSScriptRoot
$project = [IO.Path]::GetFullPath((Join-Path $workshop '..\..'))
$scratch = Join-Path $project 'test-results\dreamcast-mechanic-originals'
New-Item -ItemType Directory -Force -Path $scratch | Out-Null

function Invoke-MechanicsSnapshot([string]$Name) {
    $log = Join-Path $scratch "$Name.log"
    $arguments = @('--headless', '--path', '.', '--script',
        "res://experiments/dreamcast_mechanics/originals/$Name.gd",
        '--log-file', ('"{0}"' -f $log), '--quit-after', '3000')
    $savedAppData = $env:APPDATA
    try {
        $env:APPDATA = $scratch
        $process = Start-Process -FilePath $Godot -WorkingDirectory $project -ArgumentList $arguments -WindowStyle Hidden -PassThru
    } finally {
        $env:APPDATA = $savedAppData
    }
    if (-not $process.HasExited) { $process.PriorityClass = 'BelowNormal' }
    $process.WaitForExit()
    Get-Content -LiteralPath $log
    if ($process.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:' -Quiet)) {
        throw "Godot could not complete $Name. See $log"
    }
}

Invoke-MechanicsSnapshot 'extract'
if ($Audit) {
    Invoke-MechanicsSnapshot 'headroom'
    Push-Location -LiteralPath $workshop
    try {
        node capture.mjs 'proof.html?ids=none' audit 576 400 originals/audit.mjs
        if ($LASTEXITCODE -ne 0) { throw 'Browser audit failed.' }
    } finally {
        Pop-Location
    }
}
