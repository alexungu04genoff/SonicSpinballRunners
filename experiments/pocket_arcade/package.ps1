# Build the offline Windows playtest with a local, standalone release template.
# Run from any directory. The working checkout is never exported as a whole.
[CmdletBinding()]
param(
    [string]$GodotPath = 'C:\Program Files\Godot\Godot.exe',
    [string]$WindowsTemplate,
    [switch]$ReuseSkyline
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$game = Join-Path $PSScriptRoot 'godot'
$output = Join-Path $repo 'test-results\pocket-arcade'
$target = Join-Path $output 'Bumper Shot\Bumper Shot.exe'
$archive = Join-Path $repo 'test-results\low-end-windows-build\Spinball Runners PC-20261201-150703.zip'
$engine = (Resolve-Path -LiteralPath $GodotPath).Path
$utf8 = New-Object System.Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force -Path $output | Out-Null
$work = (New-Item -ItemType Directory -Path (Join-Path $output ('pack-' + [guid]::NewGuid().ToString('N')))).FullName
$release = Join-Path $work 'release'
$exe = Join-Path $work 'template.exe'
$published = Join-Path $release 'Bumper Shot.exe'
$snapshot = Join-Path $work 'project'
$originalSource = $env:POCKET_SOURCE
$originalReview = $env:POCKET_REVIEW
$profile = Join-Path $work 'profile'
$originalAppData = $env:APPDATA
$originalLocalData = $env:LOCALAPPDATA

function Invoke-PocketBuildStep {
    param([string]$Executable, [string]$Arguments, [string]$Step, [string]$Expected)
    $standard = Join-Path $work "$Step.log"
    $errors = Join-Path $work "$Step.err"
    $process = Start-Process -FilePath $Executable -WindowStyle Hidden -WorkingDirectory $release -Wait -PassThru `
        -ArgumentList ("--headless " + $Arguments) -RedirectStandardOutput $standard -RedirectStandardError $errors
    $log = [IO.File]::ReadAllText($standard) + [IO.File]::ReadAllText($errors)
    if ($process.ExitCode -ne 0 -or $log -match 'ERROR:' -or -not $log.Contains($Expected)) {
        throw "Failed $Step (exit $($process.ExitCode)). $log"
    }
    Write-Output "$Step passed"
}

try {
    New-Item -ItemType Directory -Path $release, $profile | Out-Null
    $env:APPDATA = $profile
    $env:LOCALAPPDATA = $profile
    if ($WindowsTemplate) {
        Copy-Item -LiteralPath $WindowsTemplate -Destination $exe
    } else {
        if (-not (Test-Path -LiteralPath $archive)) {
            throw 'Pass -WindowsTemplate with a local Godot 4.7.2 windows_release_x86_64.exe.'
        }
        # This archive separated the unmodified stock executable from the game PCK.
        $source = [IO.Compression.ZipFile]::OpenRead($archive)
        try {
            [IO.Compression.ZipFileExtensions]::ExtractToFile($source.GetEntry('Sonic Spinball Runners.exe'), $exe)
        } finally {
            $source.Dispose()
        }
        if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne 'D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562') {
            throw 'The archived engine differs from the verified release template.'
        }
    }
    Invoke-PocketBuildStep $exe '--version' 'runtime' '4.7.2.stable.official.ed1daf0bf'
    Invoke-PocketBuildStep $engine '--version' 'editor' '4.7.2.stable.official.ed1daf0bf'
    $manifest = Join-Path $output 'Skyline.json'
    if (-not $ReuseSkyline -or -not (Test-Path -LiteralPath $manifest)) {
        & (Join-Path $PSScriptRoot 'bake-skyline.ps1') -GodotPath $engine
    }
    # Ship only the playtest. No workshop navigation, debug tools, binder,
    # other games, save data, tests or editor UI are present in this snapshot.
    New-Item -ItemType Directory -Path (Join-Path $snapshot 'addons') -Force | Out-Null
    foreach ($name in @('playtest.tscn','playtest.gd','board_loading.gd','lesson.gd','playtest_decks.json','build_hand.gd',
            'arcade_ui.gd','arcade_art.gd','catalog.json','bank_rules.gd','battle.gd',
            'battle_card.gd','shot_guide.gd','table_motion.gd','card.gd','card_scenery.gd',
            'keywords.gd','pack_opening.gd','pack_draw.gd')) {
        Copy-Item -LiteralPath (Join-Path $game $name) -Destination $snapshot
    }
    $env:POCKET_SOURCE = $repo
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'playtest_export') -Destination (Join-Path $snapshot 'addons\playtest_export') -Recurse
    $project = [IO.File]::ReadAllText((Join-Path $game 'project.godot')).Replace('config/name="Pocket Arcade"','config/name="Bumper Shot"').Replace('res://main.tscn','res://playtest.tscn')
    $project += @'

[editor]
export/convert_text_resources_to_binary=false

[editor_plugins]
enabled=PackedStringArray("res://addons/playtest_export/plugin.cfg")
'@
    [IO.File]::WriteAllText((Join-Path $snapshot 'project.godot'), $project, $utf8)
    $template = $exe.Replace('\','/')
    [IO.File]::WriteAllText((Join-Path $snapshot 'export_presets.cfg'), @"
[preset.0]
name="Bumper Shot"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="addons/*"
script_export_mode=0

[preset.0.options]
custom_template/release="$template"
binary_format/architecture="x86_64"
binary_format/embed_pck=true
debug/export_console_wrapper=0
codesign/enable=false
application/modify_resources=false
"@, $utf8)
    Invoke-PocketBuildStep $engine ('--path "{0}" --import' -f $snapshot) 'import' 'Godot Engine'
    Invoke-PocketBuildStep $engine ('--path "{0}" --export-release "Bumper Shot" "{1}"' -f $snapshot,$published) 'export' 'Embedded Skyline and 100 portraits'
    if (@(Get-ChildItem -LiteralPath $release -Force).Count -ne 1) { throw 'Expected a single Windows executable.' }
    Invoke-PocketBuildStep $published '--quit-after 300' 'launch' 'Bumper Shot scenery ready / green_hill'
    $env:POCKET_REVIEW = $work
    $check = Join-Path $game 'playtest_check.gd'
    Invoke-PocketBuildStep $engine ('--main-pack "{0}" --script "{1}" --quit-after 3600' -f $published,$check) 'playtest' 'Bumper Shot verification passed'
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    Copy-Item -LiteralPath $published -Destination $target -Force
    Write-Output "Verified $target"
} finally {
    $env:POCKET_REVIEW = $originalReview
    $env:POCKET_SOURCE = $originalSource
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalData
    $resolved = (Resolve-Path -LiteralPath $work).Path
    if ((Split-Path $resolved -Parent) -eq (Resolve-Path -LiteralPath $output).Path -and
        (Split-Path $resolved -Leaf) -match '^pack-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
