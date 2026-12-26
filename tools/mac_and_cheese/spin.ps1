[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$SourceRoot,
    [Parameter(Mandatory)][string]$Project,
    [Parameter(Mandatory)][string]$GodotPath
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) { throw "Missing Godot: $GodotPath" }
if ((Test-Path -LiteralPath $Project) -and (Get-ChildItem -LiteralPath $Project -Force)) {
    throw "Spinball staging requires a new or empty directory: $Project"
}
New-Item -ItemType Directory -Force -Path $Project | Out-Null

# The real-time presenters and terrain shaders are shared with several labs.
# Stage those dependencies without the authoring scenes, captures or other games.
$excluded = @('*.bake', 'local', 'captures', 'source', 'diagnostics', 'act_editor',
    (Join-Path $SourceRoot 'assets\ui\buddies\pilot'), (Join-Path $SourceRoot 'assets\ui\buddies\sra'),
    (Join-Path $SourceRoot 'assets\ui\buddies\runners'))
$unused = @('*.tscn', 'lab.gd', 'visual_lab.gd', 'green_hill_presentation.gd', 'paint_atlas.gd',
    '*_smoke.gd', 'portable_editor.gd', 'theme_example.gd', 'authored_act_playtest.gd', 'playtest_presentation.gd',
    'backdrop.gdshader', 'floor.gdshader', 'chart.gdshader', 'compass.gdshader')
foreach ($folder in @('assets', 'data\atmospheres', 'data\characters', 'data\teams', 'data\types',
        'scripts', 'third_party\retro', 'experiments\visual_lab',
        'experiments\emerald_coast_texture_choices\swatches',
        'experiments\emerald_coast_texture_refined\swatches')) {
    & robocopy (Join-Path $SourceRoot $folder) (Join-Path $Project $folder) /E /XJ /R:2 /W:1 /MT:8 /XD $excluded /XF $unused /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not snapshot $folder" }
}
foreach ($relative in @('scenes\prototype_run.tscn', 'scenes\ui\runner_card.tscn', 'scenes\act_baker.tscn',
        'scripts\diagnostics\render_audit.gd', 'scripts\diagnostics\shadow_review.gd',
        'experiments\character_reels\eggmobile_presenter.gd', 'experiments\retro_shadow_lab\receivers.gd',
        'experiments\retro_ao_lab\bands.gdshaderinc', 'experiments\retro_ao_lab\contact.gdshaderinc',
        'experiments\retro_ao_lab\receivers.gd', 'experiments\retro_ao_lab\depth_source.gd')) {
    $target = Join-Path $Project $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    Copy-Item -LiteralPath (Join-Path $SourceRoot $relative) -Destination $target
}
Get-ChildItem (Join-Path $SourceRoot 'data') -Filter '*.tres' -File | Copy-Item -Destination (Join-Path $Project 'data')
$geometry = Join-Path $Project 'scripts\act_editor'
New-Item -ItemType Directory -Path $geometry | Out-Null
foreach ($script in @('act_geometry', 'composite_terrain', 'decor_scatter', 'decor_slots', 'editor_selection',
        'gameplay_objects', 'gameplay_preview', 'preview_dimensions', 'ring_trails', 'switch_banks',
        'terrain_history', 'terrain_shapes')) {
    Copy-Item -LiteralPath (Join-Path $SourceRoot "scripts\act_editor\$script.gd") -Destination $geometry
}
$acts = Join-Path $Project 'data\acts\Authored'
$pilot = Join-Path $Project 'assets\ui\buddies\pilot'
New-Item -ItemType Directory -Force -Path $acts, $pilot, (Join-Path $Project 'data\endless'),
    (Join-Path $Project 'docs'), (Join-Path $Project 'addons'), (Join-Path $Project 'tests') | Out-Null
foreach ($number in 1..30) {
    $board = Join-Path $SourceRoot "data\acts\Authored\Board $number"
    Copy-Item -LiteralPath "$board.tres" -Destination $acts
    if (Test-Path -LiteralPath "$board.scenery.cfg") { Copy-Item -LiteralPath "$board.scenery.cfg" -Destination $acts }
}
# Bakes are optional input. spin_bakes.gd verifies every staged copy before
# reuse and the orchestrator re-bakes stale or absent themes in this snapshot.
$sidecars = @('data\endless\assets.bake', 'data\endless\themes.bake')
$sidecars += @(1..30 | ForEach-Object { "data\acts\Authored\Board $_.bake" })
foreach ($folder in $sidecars) {
    $from = Join-Path $SourceRoot $folder
    if (-not (Test-Path -LiteralPath $from -PathType Container)) { continue }
    & robocopy $from (Join-Path $Project $folder) '*.res' /S /XJ /R:2 /W:1 /MT:8 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not snapshot $folder" }
}

# Leave .gdignore and any archive out of this copy. The normal export plugin
# retains source PNGs alongside imports, including the 48 private Pilot images.
Copy-Item -LiteralPath (Join-Path $SourceRoot 'docs\buddy_100_candidates.json') -Destination (Join-Path $Project 'docs')
$sourceArt = Join-Path $SourceRoot 'assets\ui\buddies\pilot'
Copy-Item -LiteralPath (Join-Path $sourceArt 'sources.json') -Destination $pilot
$manifest = [IO.File]::ReadAllText((Join-Path $pilot 'sources.json')) | ConvertFrom-Json
if (@($manifest.PSObject.Properties).Count -ne 48) { throw 'Expected 48 extra Buddy portraits.' }
foreach ($row in $manifest.PSObject.Properties) {
    if ($row.Name -notmatch '^[a-z0-9_]+$') { throw 'Invalid pilot ID.' }
    $name = $row.Name + '.png'
    $image = Join-Path $sourceArt $name
    if (-not (Test-Path -LiteralPath $image)) { throw "Missing $name. Run tools\import_buddy_pilot.ps1 with the local portrait archive." }
    Copy-Item -LiteralPath $image -Destination $pilot
    if ((Get-FileHash -LiteralPath (Join-Path $pilot $name) -Algorithm SHA256).Hash -ne $row.Value.sha256) {
        throw "Unexpected source portrait for $name"
    }
}

# Fail closed if an upstream change invalidates a snapshot-only integration point.
function Set-SpinballSnapshotText([string]$Relative, [string]$Before, [string]$After) {
    $path = Join-Path $Project $Relative
    $text = [IO.File]::ReadAllText($path)
    if (-not $text.Contains($Before) -or $text.IndexOf($Before) -ne $text.LastIndexOf($Before)) {
        throw "Expected one integration point in $Relative for $Before"
    }
    [IO.File]::WriteAllText($path, $text.Replace($Before, $After))
}
Set-SpinballSnapshotText 'scripts\prototype\buddy_pilot.gd' 'static func enabled() -> bool:' @'
static func enabled() -> bool:
 if ProjectSettings.get_setting("playtest/felix_pilot", false): return not Engine.is_editor_hint()
'@
# Decode the packed original bytes, preserving the Pilot's mipmap generation.
Set-SpinballSnapshotText 'scripts\prototype\buddy_cards.gd' '   var image := Image.load_from_file(path)' @'
   var image := Image.new()
   image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))
'@
# Seed the existing options once. Avoid altering the shared bake pipeline or
# overriding any graphics settings chosen on a previous launch.
Set-SpinballSnapshotText 'scripts\prototype\session.gd' 'func _ready() -> void:' @'
static func felix_desktop_default(adapter: String) -> bool:
 return adapter.to_lower().begins_with("apple m")

func _ready() -> void:
 var graphics := preload("res://scripts/rendering_options.gd")
 if not FileAccess.file_exists(graphics.settings_path) and felix_desktop_default(RenderingServer.get_video_adapter_name()):
  graphics.update_quality(graphics.preset("desktop"))
'@
# The terrain contact renderer preloads this shared helper through render_audit.
Copy-Item -LiteralPath (Join-Path $SourceRoot 'tests\render_profile_support.gd') -Destination (Join-Path $Project 'scripts\diagnostics')
Set-SpinballSnapshotText 'scripts\diagnostics\render_audit.gd' 'res://tests/render_profile_support.gd' 'res://scripts/diagnostics/render_profile_support.gd'
Set-SpinballSnapshotText 'scripts\prototype\session.gd' ' _add_keywords(footer)' @'
 _add_keywords(footer)
 var playtest_data := get_node_or_null("/root/PlaytestData")
 if playtest_data != null:
  var data_button := _action(footer, "Data", Callable(playtest_data, "open"))
  data_button.theme_type_variation = &"SetupSecondary"
  data_button.tooltip_text = "Playtest Data"
'@

$plugin = Join-Path $SourceRoot 'tools\prototype_export'
Copy-Item -LiteralPath $plugin -Destination (Join-Path $Project 'addons\prototype_export') -Recurse
$tests = @('prototype_package_regression', 'runtime_models_regression', 'character_team_regression', 'buddy_pilot_regression')
foreach ($test in $tests + 'geometry_budget_regression') {
    Copy-Item -LiteralPath (Join-Path $SourceRoot "tests\$test.gd") -Destination (Join-Path $Project 'tests')
}
foreach ($script in @('spin_regression', 'spin_bakes')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot "$script.gd.in") -Destination (Join-Path $Project "tests\$script.gd")
}
$defaults = [IO.File]::ReadAllText((Join-Path $plugin 'all_content_defaults.cfg'))
$defaults += @'

physics={"fall_speed":100,"gravity":120,"roll_speed":100,"bumper_boost":50,"flipper_boost":50,"loop_boost":100,"scale_with_combo":true,"combo_boost":10}
'@
[IO.File]::WriteAllText((Join-Path $Project 'data\prototype_export_defaults.cfg'), $defaults)
$settings = [IO.File]::ReadAllText((Join-Path $SourceRoot 'project.godot'))
$settings = $settings -replace 'config/name="[^"]+"', 'config/name="Sonic Spinball Runners - Felix Edition"'
$settings = $settings.Replace('[rendering]', @'
[rendering]
textures/vram_compression/import_etc2_astc=true
textures/vram_compression/import_s3tc_bptc=true
'@)
$settings += @'

[playtest]
felix_pilot=true

[editor]
export/convert_text_resources_to_binary=false

[compression]
formats/zstd/compression_level=9

[editor_plugins]
enabled=PackedStringArray("res://addons/prototype_export/plugin.cfg")
'@
[IO.File]::WriteAllText((Join-Path $Project 'project.godot'), $settings)
$metadata = [pscustomobject]@{
    IncludeFilter = 'assets/**/*.png,assets/**/*.md,scripts/**/*.gd,scripts/**/*.gdshader,scripts/**/*.gdshaderinc,data/**/*.scenery.cfg,data/atmospheres/*.cfg,data/prototype_export_defaults.cfg,assets/ui/buddies/rumble_party/sources.json,assets/ui/buddies/pilot/sources.json,docs/buddy_100_candidates.json'
    ExcludeFilter = 'addons/prototype_export/*,tests/*,scenes/act_baker.tscn,scripts/endless/act_baker.gd,experiments/visual_lab/asset_manifest.json,assets/audio/runners/sources.json,assets/ui/hud/sources.json'
    Tests = @(($tests + 'spin_regression') | ForEach-Object { "res://tests/$_.gd" })
}
[IO.File]::WriteAllText("$Project-build.json", ($metadata | ConvertTo-Json))
return $metadata
