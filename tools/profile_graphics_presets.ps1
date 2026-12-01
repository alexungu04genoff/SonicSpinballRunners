[CmdletBinding()]
param(
    [string]$GodotPath = "$env:ProgramFiles\Godot\Godot.exe",
    [string]$Renderer = 'auto',
    [string]$RenderingDriver = 'auto',
    [string]$Theme = 'green_hill',
    [string]$Act = 'res://data/acts/Authored/First Try Smooth Decor.tres',
    [ValidateRange(120,5000)][int]$Samples = 180,
    [switch]$Bake
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$graphics = & (Join-Path $project 'scripts/rendering/launch_options.ps1') -Renderer $Renderer -Driver $RenderingDriver
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) { throw "Godot executable missing at $GodotPath" }
if ($Act -notmatch '^res://[^"]+\.tres$' -or $Theme -notmatch '^[a-z_]+$') { throw 'Supply a project Act path and a theme ID.' }

Add-Type -AssemblyName System.Windows.Forms
$screens = [Windows.Forms.Screen]::AllScreens
$screen = $screens | Where-Object { -not $_.Primary } | Select-Object -First 1
if (-not $screen) { $screen = [Windows.Forms.Screen]::PrimaryScreen }
$desktop = [Windows.Forms.SystemInformation]::VirtualScreen
$area = $screen.WorkingArea
$position = '{0},{1}' -f ($area.Left - $desktop.Left + 12), ($area.Top - $desktop.Top + 32)
$size = '{0}x{1}' -f [Math]::Min(1280, $area.Width - 32), [Math]::Min(900, $area.Height - 72)
$relative = 'test-results/graphics-presets/' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
$output = Join-Path $project $relative
$null = New-Item -ItemType Directory -Path $output -Force

if ($Bake) {
    $bakeArgs = @('--headless','--path','.', 'res://scenes/act_baker.tscn','--', ('"--act={0}"' -f $Act), "--theme=$Theme")
    $baker = Start-Process -FilePath $GodotPath -WorkingDirectory $project -ArgumentList $bakeArgs -WindowStyle Hidden -Wait -PassThru `
        -RedirectStandardOutput (Join-Path $output 'bake.out') -RedirectStandardError (Join-Path $output 'bake.err')
    if ($baker.ExitCode -ne 0) { throw "The benchmark Act could not be baked. Logs are in $output." }
}

foreach ($profile in 'desktop','laptop-85','laptop-75','low') {
    $argsList = @('--path','.', '--screen',[string][array]::IndexOf($screens,$screen),
        '--position',$position, '--resolution',$size) + $graphics.Engine + @(
        '--script','res://tests/render_cost_profile.gd','--','--seed=18',"--graphics-profile=$profile",
        ('"--profile-act={0}"' -f $Act),"--profile-theme=$Theme","--profile-samples=$Samples",
        "--profile-output=res://$relative/$profile.json")
    $run = Start-Process -FilePath $GodotPath -WorkingDirectory $project -ArgumentList $argsList -WindowStyle Hidden -Wait -PassThru `
        -RedirectStandardOutput (Join-Path $output "$profile.out") -RedirectStandardError (Join-Path $output "$profile.err")
    if ($run.ExitCode -ne 0) { throw "$profile exited with code $($run.ExitCode). For stale Act data, rerun with -Bake. Logs are in $output." }
    $report = Get-Content -Raw -LiteralPath (Join-Path $output "$profile.json") | ConvertFrom-Json
    if ($report.fallback_builds -ne 0) { throw "Refresh the $Theme bake for $Act before comparing profiles. Results are in $output." }
    foreach ($phase in $report.phases) {
        [pscustomobject]@{ Profile = $profile; Block = $phase.phase; Device = $report.device; Renderer = $report.renderer
            MedianMs = $phase.frame_ms_median; P95Ms = $phase.frame_p95_ms; Draws = $phase.draws_median
            GpuMs = if ($report.renderer -ne 'gl_compatibility') { $phase.render_gpu_ms_median } else { $null } }
    }
}
Write-Host "Reports and playfield captures saved to $output"
