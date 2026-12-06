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
Write-Output $next
