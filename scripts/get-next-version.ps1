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

if ($latestTag -and $current -gt $latestTag) {
    # A hand-set minor or major version is ahead of every tag: release it as-is.
    Write-Output $currentText
    return
}

$base = if ($latestTag -and $latestTag -gt $current) { $latestTag } else { $current }
Write-Output ('{0}.{1}.{2}' -f $base.Major, $base.Minor, ($base.Build + 1))
