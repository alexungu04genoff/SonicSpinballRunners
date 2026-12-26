# Stage the native workshop. The separate Windows playtest has a progression
# gate and deliberately omits the workshop collection, sandbox and cheats.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$SourceRoot,
    [Parameter(Mandatory)][string]$Project,
    [string]$GodotPath = 'C:\Program Files\Godot\Godot.exe'
)
$ErrorActionPreference = 'Stop'
$arcade = Join-Path $SourceRoot 'experiments\pocket_arcade'
$game = Join-Path $arcade 'godot'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (Test-Path -LiteralPath $Project) { throw "Expected a new workshop staging path at $Project" }
$Project = (New-Item -ItemType Directory -Path $Project -Force).FullName
$skyline = "$Project-skyline"
& (Join-Path $arcade 'bake-skyline.ps1') -GodotPath $GodotPath -OutputPath $skyline

foreach ($file in @('main.gd', 'arcade_ui.gd', 'arcade_art.gd', 'catalog.json', 'rewards.gd',
        'bank_rules.gd', 'battle.gd', 'battle_card.gd', 'shot_guide.gd', 'table_motion.gd', 'card.gd',
        'card_scenery.gd', 'keywords.gd', 'pack_opening.gd', 'pack_draw.gd',
        'boosters.gd', 'collection.gd', 'deck_builder.gd')) {
    Copy-Item -LiteralPath (Join-Path $game $file) -Destination $Project
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'bumper.gd') -Destination $Project
$scene = [IO.File]::ReadAllText((Join-Path $game 'main.tscn')).Replace('res://main.gd', 'res://bumper.gd')
[IO.File]::WriteAllText((Join-Path $Project 'main.tscn'), $scene, $utf8)

$plugin = Join-Path $Project 'addons\playtest_export'
New-Item -ItemType Directory -Force -Path $plugin | Out-Null
foreach ($file in @('plugin.gd', 'plugin.cfg')) {
    Copy-Item -LiteralPath (Join-Path $arcade "playtest_export\$file") -Destination $plugin
}
Copy-Item -LiteralPath (Join-Path $skyline 'Skyline.json') -Destination (Join-Path $plugin 'Skyline.manifest')
$settings = [IO.File]::ReadAllText((Join-Path $game 'project.godot')).Replace(
    'config/name="Pocket Arcade"', 'config/name="Bumper Shot - Felix Debug Edition"')
$settings += @'

[editor]
export/convert_text_resources_to_binary=false

[editor_plugins]
enabled=PackedStringArray("res://addons/playtest_export/plugin.cfg")
'@
[IO.File]::WriteAllText((Join-Path $Project 'project.godot'), $settings, $utf8)
