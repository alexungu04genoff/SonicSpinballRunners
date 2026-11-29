param(
 [ValidateSet('default','snow','sunset','bad-future','moonlit','hill-top','studiopolis','casino-forest')]
 [string]$Variant = 'casino-forest',
 [switch]$Capture,
 [switch]$Build,
 [switch]$Bake
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$godot = 'C:/Program Files/Godot/Godot.exe'
$output = Join-Path $project 'test-results/atmosphere-showcase'
New-Item -ItemType Directory -Path $output -Force | Out-Null
$recipes = @{
 'default'=@('green_hill','default'); 'snow'=@('green_hill','GH1')
 'sunset'=@('green_hill','GH2'); 'bad-future'=@('green_hill','GH3')
 'moonlit'=@('green_hill','moonlit'); 'hill-top'=@('green_hill','hill_top')
 'studiopolis'=@('casino_night','CN3'); 'casino-forest'=@('casino_night','CN7')
}
$recipe = $recipes[$Variant]
$act = 'res://data/acts/Experiments/atmosphere_review.tres'
$arguments = @('--path',('"'+$project+'"'),'--audio-driver','Dummy')
if ($Build) {
 $arguments += @('--headless','--script','res://experiments/atmosphere_showcase/build.gd')
 $label = 'build'
} elseif ($Bake) {
 $arguments += @('--headless','res://scenes/act_baker.tscn','--',('--theme='+$recipe[0]),('--act='+$act))
 $label = 'bake-'+$recipe[0]
} else {
 # Checked Windows layout: DISPLAY1 is the secondary 1920x1200 screen.
 # Godot's virtual-desktop origin makes its launch position non-negative.
 $arguments += @('--screen','0','--position','0,0','--fullscreen','--rendering-method','forward_plus','--rendering-driver','d3d12')
 if ($Capture) { $arguments += @('--script','res://experiments/atmosphere_showcase/capture.gd') }
 else { $arguments += 'res://scenes/prototype_run.tscn' }
 $arguments += @('--','--act',$act,('--theme='+$recipe[0]),('--atmosphere='+$recipe[0]+':'+$recipe[1]),('--label='+$Variant))
 if (-not $Capture) { $arguments += '--tour' }
 $label = $Variant
}
$arguments = @('--log-file',('"'+(Join-Path $output ($label+'.log'))+'"')) + $arguments
$process = Start-Process $godot -WorkingDirectory $project -WindowStyle Hidden -PassThru -ArgumentList $arguments
if (-not ($Capture -or $Build -or $Bake)) { Write-Output ('Review opened: '+$Variant); return }
if (-not $process.WaitForExit(240000)) { $process.Kill(); throw 'Review timed out' }
Get-Content (Join-Path $output ($label+'.log')) -Tail 4
if ($process.ExitCode -ne 0) { throw ('Godot review failed: '+$process.ExitCode) }
