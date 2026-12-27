[CmdletBinding()]
param(
    [string]$InstancePath = "$env:APPDATA\PrismLauncher\instances\Foursworn 1.21.1"
)

# Read-only drift check between the pack in this repository and a Prism instance.
# The fix for any reported drift is .\scripts\sync-instance.ps1 - this script never
# writes to the instance and never touches saves, options or logs.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$gameDir = Join-Path $InstancePath 'minecraft'

# The default path carries the pack name from before the rename, so fall back to the
# one packwiz-managed Prism instance when -InstancePath was not given.
if (-not $PSBoundParameters.ContainsKey('InstancePath') -and -not (Test-Path -LiteralPath $gameDir)) {
    $instancesRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
    $candidates = @(Get-ChildItem -LiteralPath $instancesRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'minecraft\packwiz.json') })
    if ($candidates.Count -eq 1) {
        $InstancePath = $candidates[0].FullName
        $gameDir = Join-Path $InstancePath 'minecraft'
        Write-Output "default instance is gone, checking $InstancePath"
    }
}

if (-not (Test-Path -LiteralPath $gameDir)) {
    throw "Not a Prism instance folder (no minecraft subfolder): $InstancePath"
}

$indexPath = Join-Path $root 'index.toml'
if (-not (Test-Path -LiteralPath $indexPath)) {
    throw 'index.toml is missing from the repository'
}

$indexText = Get-Content -LiteralPath $indexPath -Raw
$indexEntries = @{}
foreach ($block in [regex]::Matches($indexText, '(?s)\[\[files\]\]\s*(.*?)(?=\[\[files\]\]|\z)')) {
    $body = $block.Groups[1].Value
    $file = [regex]::Match($body, '(?m)^file = "(.+)"').Groups[1].Value
    $hash = [regex]::Match($body, '(?m)^hash = "(.+)"').Groups[1].Value
    if ($file -and $hash) { $indexEntries[$file] = $hash }
}
if ($indexEntries.Count -eq 0) {
    throw 'index.toml lists no files; run tools\packwiz.exe refresh or scripts\validate.ps1'
}

$drift = 0
$expectedJars = @{}
foreach ($file in Get-ChildItem -LiteralPath (Join-Path $root 'mods') -File -Filter '*.pw.toml') {
    $content = Get-Content -LiteralPath $file.FullName -Raw
    $side = [regex]::Match($content, '(?m)^side = "([^"]+)"').Groups[1].Value
    if ($side -eq 'server') { continue }

    $filename = [regex]::Match($content, '(?m)^filename = "([^"]+)"').Groups[1].Value
    if (-not $filename) {
        $url = [regex]::Match($content, '(?m)^url = "([^"]+)"').Groups[1].Value
        if ($url) { $filename = [System.Uri]::UnescapeDataString(($url -split '/')[-1]) }
    }
    if (-not $filename) {
        Write-Output "drift   unreadable metadata  mods\$($file.Name) has no filename or download url"
        $drift++
        continue
    }
    $expectedJars[$filename] = $file.Name
}

foreach ($file in $indexEntries.Keys | Sort-Object) {
    if ($file -match '^mods/[^/]+\.pw\.toml$') { continue }

    $target = Join-Path $gameDir ($file -replace '/', [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $target)) {
        Write-Output "drift   missing  $file"
        $drift++
        continue
    }
    $actual = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $indexEntries[$file]) {
        Write-Output "drift   differs  $file"
        $drift++
    }
}

foreach ($jar in $expectedJars.Keys | Sort-Object) {
    $target = Join-Path $gameDir ("mods\" + $jar)
    if (-not (Test-Path -LiteralPath $target)) {
        Write-Output "drift   missing jar  mods/$jar (from mods/$($expectedJars[$jar]))"
        $drift++
    }
}

$instanceMods = Join-Path $gameDir 'mods'
if (Test-Path -LiteralPath $instanceMods) {
    foreach ($jar in Get-ChildItem -LiteralPath $instanceMods -File -Filter '*.jar' | Sort-Object Name) {
        if (-not $expectedJars.ContainsKey($jar.Name)) {
            if ($jar.Name -like 'sighmonk_testkit-*.jar') {
                # Dev-only client testkit installed by scripts\agent-testkit.ps1 -Action install.
                Write-Output "agent   testkit  mods/$($jar.Name) (not part of the pack)"
                continue
            }
            Write-Output "drift   extra jar  mods/$($jar.Name)"
            $drift++
        }
    }
}

if ($drift -gt 0) {
    Write-Output "instance drift: $drift difference(s) between the pack and $gameDir"
    Write-Output 'run .\scripts\sync-instance.ps1 to install the pack, then remove extra jars listed above'
    exit 1
}

Write-Output "ok instance matches the pack ($($indexEntries.Count) index files, $($expectedJars.Count) mod jars)"
