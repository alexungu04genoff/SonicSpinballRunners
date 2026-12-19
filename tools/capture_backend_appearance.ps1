param(
 [string]$OutputDirectory = 'test-results/backend/before',
 [string[]]$Renderers = @('forward_plus', 'gl_compatibility'),
 [string[]]$Cases = @('casino_night:CN1', 'ice_cap:default', 'aquarium_park:default', 'egg_fleet:EF2'),
 [string]$GodotPath = 'C:/Program Files/Godot/Godot.exe',
 [int]$Screen = 0,
 [switch]$Ablation,
 [switch]$Profile,
 [switch]$LowPower,
 [switch]$CompareResponse
)
$ErrorActionPreference = 'Stop'
$project = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$destination = [IO.Path]::GetFullPath((Join-Path $project $OutputDirectory))
# The script checks this screen against Godot's primary screen before rendering.
# --screen selects it at launch, before the first window can appear.
foreach ($renderer in $Renderers) {
 foreach ($case in $Cases) {
  $theme, $variant = $case.Split(':')
  $output = Join-Path (Join-Path $destination $renderer) $theme
  if (Test-Path -LiteralPath (Join-Path $output 'manifest.json')) { throw "Choose a fresh output directory: $output" }
  New-Item -ItemType Directory -Force $output | Out-Null
  $driver = if ($renderer -eq 'forward_plus') { 'vulkan' } else { 'opengl3' }
  $arguments = @('--path', ('"{0}"' -f $project), '--screen', $Screen, '--resolution', '1440x1000',
   '--windowed', '--rendering-method', $renderer, '--rendering-driver', $driver,
   '--audio-driver', 'Dummy', '--script', 'res://tests/backend_appearance_capture.gd', '--',
   ('--theme=' + $theme), ('--variant=' + $variant), ('"--output={0}"' -f $output))
  if ($Ablation) { $arguments += '--ablation' }
  if ($Profile) { $arguments += '--profile' }
  if ($LowPower) { $arguments += '--low-power' }
  if ($CompareResponse) { $arguments += '--compare-response' }
  $process = Start-Process $GodotPath -ArgumentList $arguments -WindowStyle Hidden -PassThru `
   -RedirectStandardOutput (Join-Path $output 'run.log') -RedirectStandardError (Join-Path $output 'run.err')
  if (-not $process.WaitForExit(900000)) {
   Stop-Process -Id $process.Id
   throw "Capture timed out: $output"
  }
  $logs = (Get-Content (Join-Path $output 'run.log'), (Join-Path $output 'run.err') -Raw) -join ''
  if ($logs -match 'SCRIPT ERROR:|(?m)^ERROR:' -or $logs -notmatch 'BACKEND_CAPTURE_COMPLETE') {
   Write-Output $logs
   throw "Capture failed: $output"
  }
  Write-Output "Captured $renderer $case"
 }
}
