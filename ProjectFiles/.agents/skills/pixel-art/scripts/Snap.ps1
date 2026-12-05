[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Source,
    [ValidateRange(2,255)][int]$Colors = 255,
    [ValidateRange(1,65535)][double]$PixelSize,
    [ValidatePattern('^#?[0-9a-fA-F]{6}$')][string[]]$Palette
)

$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../../..'))
$local = Join-Path $root 'WorkFlowTH/Local'
$exe = Join-Path $local 'Tools/PixelSnapper/1.0.0/spritefusion-pixel-snapper.exe'
$expected = '45113813567BBE92171C3F3D9A2691CE74F2BCD1B2CAC97672EB092237F16ECF'
$sha = [Security.Cryptography.SHA256]::Create()
try {
    $hash = [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($exe))).Replace('-', '')
} finally { $sha.Dispose() }
if ($hash -ne $expected) {
    throw 'Missing or unexpected Pixel Snapper executable. Check the WorkFlowTH installation.'
}
$file = Get-Item -LiteralPath $Source
if ($file.PSIsContainer -or $file.Extension -notin '.png','.jpg','.jpeg') { throw 'Expected one PNG or JPEG.' }
foreach ($dir in 'WorkFlowTH','WorkFlowTH/Local','WorkFlowTH/Local/Temp') {
    $item = Get-Item -Force -LiteralPath (Join-Path $root $dir)
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked output directory.' }
}
$relative = 'WorkFlowTH/Local/Temp/snap-' + [guid]::NewGuid().ToString('N') + '.png'
$output = Join-Path $root $relative
$options = @($file.FullName, $output, "$Colors")
if ($PixelSize) { $options += @('--pixel-size', $PixelSize.ToString([Globalization.CultureInfo]::InvariantCulture)) }
if ($Palette) {
    if ($Palette.Count -gt $Colors) { throw 'Palette exceeds color limit.' }
    $options += @('--palette', (($Palette -replace '^#','') -join ','))
}
& $exe @options | Out-Host
if ($LASTEXITCODE -ne 0 -or ![IO.File]::Exists($output)) { throw 'Pixel Snapper failed.' }
$relative
