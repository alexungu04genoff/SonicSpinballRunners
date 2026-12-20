[CmdletBinding()]
param([Parameter(Mandatory)][string]$Archive)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$folder = Join-Path $PSScriptRoot '..\assets\ui\buddies\pilot'
$manifest = Get-Content -LiteralPath (Join-Path $folder 'sources.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Archive).Path)
try {
    $copies = @()
    foreach ($row in $manifest.PSObject.Properties) {
        if ($row.Name -notmatch '^[a-z0-9_]+$') { throw 'Invalid pilot ID.' }
        $target = Join-Path $folder ($row.Name + '.png')
        $entry = $zip.GetEntry('Portraits/' + $row.Value.buddy.Replace('/', '-') + '.png')
        if (-not $entry) { throw "Missing $($row.Value.buddy) portrait." }
        $stream = $entry.Open()
        try { $hash = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
        finally { $stream.Dispose() }
        if ($hash -ne $row.Value.sha256) { throw "Unexpected source image for $($row.Name)." }
        if (Test-Path -LiteralPath $target) {
            if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $hash) { throw "Another image already exists at $target." }
            continue
        }
        $copies += @{ Entry = $entry; Target = $target }
    }
    foreach ($copy in $copies) {
        [IO.Compression.ZipFileExtensions]::ExtractToFile($copy.Entry, $copy.Target)
    }
    Write-Output "Verified all pilot portraits. Added $($copies.Count) local images."
} finally {
    $zip.Dispose()
}
