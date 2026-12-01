[CmdletBinding()]
param(
    [string]$GodotPath,
    [string]$RenderingDriver = 'auto',
    [string]$Renderer = 'auto',
    [string]$GraphicsProfile = 'auto'
)

$ErrorActionPreference = 'Stop'
$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
if (-not $GodotPath) {
    $GodotPath = Join-Path $env:ProgramFiles 'Godot\Godot.exe'
    if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
        $command = Get-Command godot4.exe, godot.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) { $GodotPath = $command.Source }
    }
}
if (-not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
    throw 'Godot 4 was not found. Pass -GodotPath with the full executable path.'
}
# Keep the tested Windows default for the authoring canvas.
if ($Renderer -eq 'auto' -and $RenderingDriver -eq 'auto') { $RenderingDriver = 'd3d12' }
$graphics = & (Join-Path $PSScriptRoot '..\rendering\launch_options.ps1') -Renderer $Renderer -Driver $RenderingDriver -Profile $GraphicsProfile
$arguments = @('--path', ('"{0}"' -f $projectRoot)) + $graphics.Engine + @('res://scenes/act_geometry_editor.tscn')
if ($graphics.Game.Count) { $arguments += @('--') + $graphics.Game }
# The visible editor is the interactive application requested by this launcher.
$process = Start-Process -FilePath $GodotPath -ArgumentList $arguments -Wait -PassThru
if ($process.ExitCode -ne 0) {
    throw "Act Geometry Editor exited with code $($process.ExitCode)."
}
