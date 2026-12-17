[CmdletBinding()]
param(
    [string]$LogPath = '',
    [string]$PatternsPath = '',
    [switch]$ShowIgnored
)

# Scans a Prism client log against the maintained pattern list in
# scripts/client-log-patterns.json. Failures exit 1; documented third-party noise
# is summarised and never fails the scan. This is not a replacement for opening the
# skills screen in game.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
if (-not $PatternsPath) { $PatternsPath = Join-Path $PSScriptRoot 'client-log-patterns.json' }
if (-not (Test-Path -LiteralPath $PatternsPath)) {
    throw "pattern list not found: $PatternsPath"
}

if (-not $LogPath) {
    $instancePath = "$env:APPDATA\PrismLauncher\instances\Foursworn 1.21.1"
    if (-not (Test-Path -LiteralPath (Join-Path $instancePath 'minecraft'))) {
        $instancesRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
        $candidates = @(Get-ChildItem -LiteralPath $instancesRoot -Directory -ErrorAction SilentlyContinue |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'minecraft\packwiz.json') })
        if ($candidates.Count -eq 1) { $instancePath = $candidates[0].FullName }
    }
    $LogPath = Join-Path $instancePath 'minecraft\logs\latest.log'
}
if (-not (Test-Path -LiteralPath $LogPath)) {
    throw "log file not found: $LogPath (pass -LogPath or launch the instance first)"
}

$config = Get-Content -LiteralPath $PatternsPath -Raw | ConvertFrom-Json
$patterns = @($config.patterns)
if ($patterns.Count -eq 0) { throw "pattern list is empty: $PatternsPath" }

foreach ($pattern in $patterns) {
    if (-not $pattern.name -or -not $pattern.regex -or -not $pattern.doc) {
        throw "pattern entry is missing name, regex or doc in $PatternsPath"
    }
    try {
        $null = [regex]::new($pattern.regex)
    } catch {
        throw "invalid regex in pattern '$($pattern.name)': $($_.Exception.Message)"
    }
}

$findings = New-Object System.Collections.ArrayList
$ignored = @{}
$lines = @(Get-Content -LiteralPath $LogPath)
$lineNumber = 0

foreach ($line in $lines) {
    $lineNumber++
    foreach ($pattern in $patterns) {
        if (-not [regex]::IsMatch($line, $pattern.regex)) { continue }

        $ignoreProperty = $pattern.PSObject.Properties['ignore']
        $isIgnored = ($null -ne $ignoreProperty) -and [bool]$pattern.ignore
        $item = [pscustomobject]@{
            Line     = $lineNumber
            Text     = $line.Trim()
            Pattern  = $pattern.name
            Doc      = $pattern.doc
            Ignore   = $isIgnored
        }
        if ($item.Ignore) {
            if (-not $ignored.ContainsKey($pattern.name)) {
                $ignored[$pattern.name] = [pscustomobject]@{ Count = 0; FirstLine = $lineNumber; FirstText = $item.Text; Doc = $pattern.doc }
            }
            $ignored[$pattern.name].Count++
            if ($ShowIgnored) { [void]$findings.Add($item) }
        } else {
            [void]$findings.Add($item)
        }
        break
    }
}

$failed = 0
foreach ($finding in $findings) {
    if ($finding.Ignore) {
        Write-Output "ignore  line $($finding.Line)  [$($finding.Pattern)]  $($finding.Text)"
    } else {
        Write-Output "FAIL    line $($finding.Line)  [$($finding.Pattern)]  $($finding.Text)"
        $failed++
    }
    Write-Output "        see $($finding.Doc)"
}

if (-not $ShowIgnored -and $ignored.Count -gt 0) {
    $total = 0
    foreach ($entry in $ignored.Values) { $total += $entry.Count }
    Write-Output "ignored: $total documented noise line(s) - rerun with -ShowIgnored to list every one"
    foreach ($name in $ignored.Keys | Sort-Object) {
        $entry = $ignored[$name]
        Write-Output "  $($entry.Count) x $name (first at line $($entry.FirstLine), see $($entry.Doc))"
    }
}

if ($failed -gt 0) {
    Write-Output "FAIL $failed known failure pattern match(es) in $LogPath"
    exit 1
}

Write-Output "ok no known failure patterns in $LogPath ($($lines.Count) lines scanned)"
