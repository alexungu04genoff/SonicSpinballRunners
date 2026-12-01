param(
    [ValidateSet('auto','desktop','mobile','compatibility')][string]$Renderer = 'auto',
    [ValidateSet('auto','vulkan','d3d12','opengl3','opengl3_angle')][string]$Driver = 'auto',
    [ValidateSet('auto','desktop','laptop-85','laptop-75','low')][string]$Profile = 'auto'
)

$method = @{ desktop = 'forward_plus'; mobile = 'mobile'; compatibility = 'gl_compatibility' }[$Renderer]
if ($Driver -in 'opengl3','opengl3_angle') {
    if ($method -and $method -ne 'gl_compatibility') { throw "Renderer $Renderer cannot use $Driver." }
    $method = 'gl_compatibility'
} elseif ($method -eq 'gl_compatibility' -and $Driver -ne 'auto') {
    throw "Compatibility requires an OpenGL driver."
}

$engine = @()
if ($method) { $engine += @('--rendering-method', $method) }
if ($Driver -ne 'auto') { $engine += @('--rendering-driver', $Driver.ToLowerInvariant()) }
$game = @()
if ($Profile -ne 'auto') { $game += '--graphics-profile=' + $Profile.ToLowerInvariant() }
[pscustomobject]@{ Engine = $engine; Game = $game }
