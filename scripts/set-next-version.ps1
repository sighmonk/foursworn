[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$packToml = Join-Path $root 'pack.toml'
$text = Get-Content -LiteralPath $packToml -Raw

$currentText = [regex]::Match($text, '(?m)^version = "(.+)"').Groups[1].Value
if (-not $currentText) { throw 'pack.toml has no version field' }
$current = [version]$currentText

$latestTag = git -C $root tag --list 'v*' |
    ForEach-Object { [version]($_ -replace '^v', '') } |
    Sort-Object |
    Select-Object -Last 1

$base = if ($latestTag -and $latestTag -gt $current) { $latestTag } else { $current }

if ($latestTag -and $current -gt $latestTag) {
    # pack.toml was bumped by hand for a minor or major release: keep it as-is.
    Write-Output $currentText
    return
}

$next = '{0}.{1}.{2}' -f $base.Major, $base.Minor, ($base.Build + 1)

$updated = [regex]::Replace($text, '(?m)^version = ".+"', "version = `"$next`"")
[IO.File]::WriteAllText($packToml, $updated)

# FancyMenu shows the pack version on the title screen; keep it in step with the
# same bump so the menu can never advertise the previous release.
$versionFile = Join-Path $root 'config/fancymenu/assets/version.txt'
$versionDir = Split-Path -Parent $versionFile
if (-not (Test-Path -LiteralPath $versionDir)) {
    New-Item -ItemType Directory -Force -Path $versionDir | Out-Null
}
[IO.File]::WriteAllText($versionFile, "$next`n")

Write-Output $next
