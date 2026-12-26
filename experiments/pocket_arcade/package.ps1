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
$filename = 'Felix - Pocket Arcade.zip'
$target = Join-Path $output $filename
$archive = Join-Path $repo 'test-results\low-end-windows-build\Spinball Runners PC-20261201-150703.zip'
$engine = (Resolve-Path -LiteralPath $GodotPath).Path
$utf8 = New-Object System.Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force -Path $output | Out-Null
$work = (New-Item -ItemType Directory -Path (Join-Path $output ('pack-' + [guid]::NewGuid().ToString('N')))).FullName
$release = Join-Path $work 'release'
$exe = Join-Path $release 'Pocket Arcade.exe'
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
    Write-Output $log.Trim()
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
    $skyline = Join-Path $output 'Skyline.pck'
    if (-not $ReuseSkyline -or -not (Test-Path -LiteralPath $skyline)) {
        & (Join-Path $PSScriptRoot 'bake-skyline.ps1') -GodotPath $engine
    }
    Copy-Item -LiteralPath $skyline -Destination $release

    # Build a small PCK directly. Portraits load as original PNG bytes, so this
    # project needs no import database or generated textures. Godot expects a
    # class list even for a game with no class_name declarations.
    $packer = Join-Path $work 'pack.gd'
    [IO.File]::WriteAllText($packer, @'
extends SceneTree

func _init() -> void:
	quit(1)
	var work := OS.get_cmdline_user_args()[0].replace("\\", "/")
	var output := work.path_join("release")
	var assets := ProjectSettings.globalize_path("res://").path_join("../../../assets/ui").simplify_path()
	var files := {"project.godot": "res://project.godot", "catalog.json": "res://catalog.json",
		"felix.txt": work.path_join("felix.txt"), ".godot/global_script_class_cache.cfg": work.path_join("classes.cfg")}
	for name in DirAccess.get_files_at("res://"):
		if name.get_extension() in ["gd", "tscn"] and not name.ends_with("_check.gd"):
			files[name] = "res://" + name
	# The home screen loads other pages on demand. Check them before creating
	# a package that might launch correctly but fail when a button is pressed.
	for path in files:
		if path.ends_with(".gd"):
			var script := load(files[path]) as GDScript
			if script == null or not script.can_instantiate():
				push_error("Cannot compile " + path)
				return
			if path == "main.gd":
				for page in script.get_script_constant_map().FILES.values():
					if not files.has(page + ".gd"):
						push_error("Missing native page " + page)
						return
	var cards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json")).cards
	if cards.size() != 100:
		push_error("Expected 100 Buddy records.")
		return
	for id in cards:
		if not id.is_valid_identifier() or cards[id].pool not in ["standard", "pilot"]:
			push_error("Invalid Buddy catalogue entry.")
			return
		var folder := "pilot" if cards[id].pool == "pilot" else "rumble_party"
		files["art/" + id + ".png"] = assets.path_join("buddies/" + folder + "/" + id + ".png")
	var theme_path=assets.path_join("runners/runners_theme.tres")
	if not FileAccess.file_exists(theme_path) or "[ext_resource" in FileAccess.get_file_as_string(theme_path):
		push_error("The current menu style must be a self-contained theme.")
		return
	files["menu_theme.tres"]=theme_path
	var pack := PCKPacker.new()
	if pack.pck_start(output.path_join("Pocket Arcade.pck")) != OK:
		push_error("Unable to create the release PCK.")
		return
	for path in files:
		var source: String = files[path]
		if path.ends_with(".png") and Image.new().load_png_from_buffer(FileAccess.get_file_as_bytes(source)) != OK:
			push_error("Missing or unreadable image " + source)
			return
		if pack.add_file("res://" + path, source) != OK:
			push_error("Cannot pack " + source)
			return
	if pack.flush() != OK:
		push_error("Failed to finish the release PCK.")
		return
	var notices := FileAccess.open(output.path_join("Godot licenses.txt"), FileAccess.WRITE)
	notices.store_line(Engine.get_license_text())
	notices.store_line(JSON.stringify(Engine.get_copyright_info(), "  "))
	var licenses := Engine.get_license_info()
	for name in licenses:
		notices.store_line("\n" + name + "\n" + licenses[name])
	notices.close()
	print("Packed %d files including 100 Buddy portraits and the current menu theme." % files.size())
	quit(0)
'@, $utf8)
    [IO.File]::WriteAllText((Join-Path $work 'felix.txt'), 'Felix playtest', $utf8)
    [IO.File]::WriteAllText((Join-Path $work 'classes.cfg'), "list=[]`n", $utf8)
    Invoke-PocketBuildStep $engine ('--path "{0}" --script "{1}" -- "{2}"' -f $game, $packer, $work) 'pack' '100 Buddy portraits'
    Invoke-PocketBuildStep $exe '--quit-after 6' 'launch' 'Pocket Arcade ready / 100 Buddies / Felix'
    Invoke-PocketBuildStep $exe '--quit-after 3600 -- --check-skyline' 'skyline' 'Packed Skyline ready / green_hill'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Felix.txt') -Destination $release
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Play Pocket Arcade.cmd') -Destination $release
    $zip = Join-Path $work $filename
    [IO.Compression.ZipFile]::CreateFromDirectory($release, $zip, [IO.Compression.CompressionLevel]::Optimal, $false)
    $bundle = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $expected = 'Pocket Arcade.exe', 'Pocket Arcade.pck', 'Skyline.pck', 'Play Pocket Arcade.cmd', 'Felix.txt', 'Godot licenses.txt'
        if ((Compare-Object $expected $bundle.Entries.FullName) -or ($bundle.Entries | Where-Object Length -EQ 0)) {
            throw 'Unexpected files or empty entries in the playtest ZIP.'
        }
    } finally {
        $bundle.Dispose()
    }
    Move-Item -LiteralPath $zip -Destination $target -Force
    Write-Output "Verified $target"
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalData
    $resolved = (Resolve-Path -LiteralPath $work).Path
    if ((Split-Path $resolved -Parent) -eq (Resolve-Path -LiteralPath $output).Path -and
        (Split-Path $resolved -Leaf) -match '^pack-[0-9a-f]{32}$') {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
