[CmdletBinding()]
param([string]$GodotPath = 'C:\Program Files\Godot\Godot.exe', [switch]$Bake, [switch]$PlayerRun, [string]$Atmosphere = '', [string]$ActPath = '', [string]$Theme = 'green_hill', [int]$Screen = -1, [string]$Position = '', [string]$LogPath = '', [string]$RenderingDriver = 'auto', [string]$Renderer = 'auto', [string]$GraphicsProfile = 'auto')
$ErrorActionPreference = 'Stop'
$graphics = & (Join-Path $PSScriptRoot '..\rendering\launch_options.ps1') -Renderer $Renderer -Driver $RenderingDriver -Profile $GraphicsProfile
if ($Atmosphere -and $Atmosphere -notmatch '^[a-z_][a-z0-9_]*:[a-z_][a-z0-9_]*$') { throw 'Atmosphere must be theme_id:variant_id.' }
$projectRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) { throw 'Godot 4 was not found. Pass -GodotPath with its executable path.' }
$acts = @(Get-ChildItem -LiteralPath (Join-Path $projectRoot 'data\acts\Authored') -Filter '*.tres' -File)
$registry = Get-Content -LiteralPath (Join-Path $projectRoot 'scripts\themes\theme_roster.gd') -Raw
$ids = [regex]::Match($registry, '(?m)^const IDS := \[(.+)\]').Groups[1].Value
$themes = @([regex]::Matches($ids, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
if (-not $themes.Count) { throw 'No production themes found in the theme registry.' }
$numberedBoards = $PlayerRun -or [bool]$env:SSR_BUDDY_PILOT
if ($env:SSR_BUDDY_PILOT) {
    $folder = Join-Path $projectRoot 'assets\ui\buddies\pilot'
    $manifest = Get-Content -LiteralPath (Join-Path $folder 'sources.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($id in $manifest.PSObject.Properties.Name) {
        if (-not (Test-Path -LiteralPath (Join-Path $folder "$id.png") -PathType Leaf)) {
            throw "Missing $id.png. Run tools\import_buddy_pilot.ps1 -Archive <path to your portrait ZIP> first."
        }
    }
}
if ($numberedBoards) {
    $plan = Get-Content -LiteralPath (Join-Path $projectRoot 'scripts\endless\endless_plan.gd') -Raw
    $rotation = [regex]::Match($plan, '(?s)const ROTATION_PATHS := \[(.*?)\]').Groups[1].Value
    $acts = @($acts | Where-Object { $rotation.Contains('"res://data/acts/Authored/' + $_.Name + '"') })
}
$windowArguments = @()
if ($Screen -ge 0) { $windowArguments += @('--screen', [string]$Screen) }
if ($LogPath) { $windowArguments += @('--log-file', ('"{0}"' -f $LogPath)) }
if ($Position) {
    if ($Position -notmatch '^\d+,\d+$') { throw 'Position must use nonnegative Godot virtual-desktop coordinates: x,y.' }
    $windowArguments += @('--position', $Position)
}
if ($ActPath) {
    if ($Bake) { throw 'Use the editor Bake action for an individual Act. Act testing builds its own preview.' }
    if ($Atmosphere) { $Theme = $Atmosphere.Split(':')[0] }
    if ($Theme -notin $themes) { throw "Unknown theme: $Theme" }
    if ($ActPath.StartsWith('res://')) { $ActPath = Join-Path $projectRoot $ActPath.Substring(6) }
    elseif (-not [IO.Path]::IsPathRooted($ActPath)) { $ActPath = Join-Path $projectRoot $ActPath }
    $ActPath = (Resolve-Path -LiteralPath $ActPath).Path
    $arguments = $windowArguments + @('--path', ('"{0}"' -f $projectRoot)) + $graphics.Engine + @('res://scenes/prototype_run.tscn', '--', '--act', ('"{0}"' -f $ActPath), "--theme=$Theme") + $graphics.Game
    if ($Atmosphere) { $arguments += "--atmosphere=$Atmosphere" }
    # This launcher was explicitly invoked to open an interactive playtest.
    $process = Start-Process -FilePath $GodotPath -ArgumentList $arguments -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Act test exited with code $($process.ExitCode)." }
    return
}
if ($acts.Count -lt 3) { throw 'The prototype requires at least three Acts in data\acts\Authored.' }
# Windows returns timestamps with the directory listing. Check all themes
# from that listing instead of opening each Act/theme path separately.
function Test-PrototypeBakeFolder([string]$Path, [datetime]$MinimumTime = [datetime]::MinValue) {
    $folder = [IO.DirectoryInfo]::new($Path)
    if (-not $folder.Exists) { return $false }
    $current = @{}
    foreach ($file in $folder.EnumerateFiles('*.res')) {
        if ($file.LastWriteTimeUtc -ge $MinimumTime) { $current[$file.Name] = $true }
    }
    foreach ($theme in $themes) {
        if (-not $current.ContainsKey("$theme.res")) { return $false }
    }
    return $true
}
$needsBake = $Bake -or -not (Test-PrototypeBakeFolder (Join-Path $projectRoot 'data\endless\themes.bake'))
if (-not $needsBake) {
    foreach ($act in $acts) {
        $folder = Join-Path $act.DirectoryName ($act.BaseName + '.bake')
        if (-not (Test-PrototypeBakeFolder $folder $act.LastWriteTimeUtc)) {
            $needsBake = $true
            break
        }
    }
}
if ($needsBake) {
    $pool = if ($numberedBoards) { '--act-rotation' } else { '--prototype' }
    $arguments = @('--headless', '--path', ('"{0}"' -f $projectRoot), 'res://scenes/act_baker.tscn', '--', $pool)
    $process = Start-Process -FilePath $GodotPath -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw 'Prototype baking failed. See the Godot log.' }
}
if ($Bake) { return }
# The player explicitly requested an interactive game window.
$arguments = $windowArguments + @('--path', ('"{0}"' -f $projectRoot)) + $graphics.Engine + @('res://scenes/prototype_run.tscn')
if ($graphics.Game.Count -or $Atmosphere -or $PlayerRun) { $arguments += @('--') + $graphics.Game }
if ($PlayerRun) { $arguments += '--player-run' }
if ($Atmosphere) { $arguments += "--atmosphere=$Atmosphere" }
$process = Start-Process -FilePath $GodotPath -ArgumentList $arguments -Wait -PassThru
if ($process.ExitCode -ne 0) { throw "Prototype exited with code $($process.ExitCode)." }
