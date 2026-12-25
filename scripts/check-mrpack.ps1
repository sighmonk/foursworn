[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Path,
    [Parameter(Mandatory)][ValidateSet('client', 'server')][string]$Side,
    [string]$Version
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

if ($Version -and $Version -notmatch '^\d+\.\d+\.\d+$') { throw "invalid version: $Version" }

$root = Split-Path -Parent $PSScriptRoot
$archivePath = if ([IO.Path]::IsPathRooted($Path)) { $Path } else { Join-Path $root $Path }
if (-not (Test-Path -LiteralPath $archivePath)) { throw "mrpack not found: $archivePath" }

$allowedSides = if ($Side -eq 'server') { @('both', 'server') } else { @('both', 'client') }
$expected = @{}
foreach ($meta in Get-ChildItem -LiteralPath (Join-Path $root 'mods') -File -Filter '*.pw.toml') {
    $content = Get-Content -LiteralPath $meta.FullName -Raw
    $filename = [regex]::Match($content, '(?m)^filename = "([^"]+)"').Groups[1].Value
    $modSide = [regex]::Match($content, '(?m)^side = "([^"]+)"').Groups[1].Value
    if (-not $modSide) { $modSide = 'both' }
    if (-not $filename) { throw "no filename in mods/$($meta.Name)" }
    if ($allowedSides -contains $modSide) {
        $expected["mods/$($filename.ToLowerInvariant())"] = $modSide
    }
}

$actual = @{}
$indexFiles = 0
$versionError = $null
$archive = [IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    $indexEntry = $archive.Entries | Where-Object { $_.FullName -eq 'modrinth.index.json' }
    if (-not $indexEntry) { throw "modrinth.index.json is missing from $archivePath" }
    $reader = [IO.StreamReader]::new($indexEntry.Open())
    try { $index = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }

    foreach ($file in $index.files) {
        $indexFiles++
        if ($file.path -match '^mods/(.+/)?[^/]+\.jar$') {
            $actual[$file.path.ToLowerInvariant()] = $true
        }
    }
    foreach ($entry in $archive.Entries) {
        if ($entry.FullName -match '^overrides/mods/(.+/)?[^/]+\.jar$') {
            $relative = $entry.FullName -replace '^overrides/', ''
            $actual[$relative.ToLowerInvariant()] = $true
        }
    }

    if ($Version) {
        if ($index.versionId -ne $Version) {
            $versionError = "FAIL $Side mrpack versionId is $($index.versionId), expected $Version"
        } else {
            $versionEntry = $archive.Entries | Where-Object { $_.FullName -eq 'overrides/config/fancymenu/assets/version.txt' }
            if (-not $versionEntry) {
                $versionError = "FAIL $Side mrpack is missing overrides/config/fancymenu/assets/version.txt"
            } else {
                $reader = [IO.StreamReader]::new($versionEntry.Open())
                try { $stampedVersion = $reader.ReadToEnd().Trim() } finally { $reader.Dispose() }
                if ($stampedVersion -ne $Version) {
                    $versionError = "FAIL $Side mrpack version.txt says $stampedVersion, expected $Version"
                }
            }
        }
    }
} finally {
    $archive.Dispose()
}

$missing = @($expected.Keys | Where-Object { -not $actual.ContainsKey($_) } | Sort-Object)
$extra = @($actual.Keys | Where-Object { -not $expected.ContainsKey($_) } | Sort-Object)

foreach ($item in $missing) { Write-Output "FAIL $Side mrpack is missing $item" }
foreach ($item in $extra) { Write-Output "FAIL $Side mrpack has unexpected $item" }
if ($versionError) { Write-Output $versionError }

if ($missing.Count -gt 0 -or $extra.Count -gt 0 -or $versionError) {
    Write-Output "checked $Side mrpack: $($actual.Count) mods, expected $($expected.Count), $($missing.Count) missing, $($extra.Count) extra"
    exit 1
}

$versionNote = if ($Version) { ", version $Version" } else { '' }
Write-Output "ok   $Side mrpack: $($actual.Count) mods match mods/*.pw.toml ($indexFiles index files$versionNote)"
