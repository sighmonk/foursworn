[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('apply', 'restore')]
    [string]$Action,

    [string]$InstancePath = '',
    [switch]$DryRun
)

# Low-cost client profile for the marked agent instance: short render distance, flat
# graphics, muted sound and no pause on focus loss, so a test run loads and renders
# less. Pack files under config/ are never touched; the original options.txt is kept
# in the gitignored .agent folder until -Action restore puts it back.
#
#   .\scripts\agent-profile.ps1 -Action apply -DryRun
#   .\scripts\agent-profile.ps1 -Action apply
#   .\scripts\agent-profile.ps1 -Action restore

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$agentWorkspace = Join-Path $root '.agent'
$backupPath = Join-Path $agentWorkspace 'options.txt.original'
$markerName = '.foursworn-agent'

# Values are options.txt raw tokens (key:value), matching what the vanilla client
# writes on 1.21.1: graphicsMode 0 is fast, particles 2 is minimal.
$profileValues = [ordered]@{
    renderDistance       = '2'
    simulationDistance   = '5'
    graphicsMode         = '0'
    particles            = '2'
    entityShadows        = 'false'
    renderClouds         = '"false"'
    biomeBlendRadius     = '0'
    mipmapLevels         = '0'
    maxFps               = '30'
    enableVsync          = 'false'
    pauseOnLostFocus     = 'false'
    fullscreen           = 'false'
    soundCategory_master = '0.0'
}

function Resolve-AgentInstancePath {
    if ($InstancePath) { return [IO.Path]::GetFullPath($InstancePath).TrimEnd('\', '/') }
    if ($env:FOURSWORN_AGENT_INSTANCE) { return [IO.Path]::GetFullPath($env:FOURSWORN_AGENT_INSTANCE).TrimEnd('\', '/') }
    return (Join-Path $env:APPDATA 'PrismLauncher\instances\Foursworn Agent')
}

function Assert-AgentInstance {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path -LiteralPath (Join-Path $Path $markerName)) { return }
    throw "refusing to touch '$Path': it is not an agent instance (missing $markerName). The player's options.txt is never edited by this script."
}

function Test-GameRunning {
    param([Parameter(Mandatory)][string]$InstanceDir)
    $needle = $InstanceDir.TrimEnd('\', '/').Replace('/', '\') + '\'
    foreach ($proc in @(Get-CimInstance Win32_Process -Filter "Name = 'javaw.exe' OR Name = 'java.exe'" -ErrorAction SilentlyContinue)) {
        if (-not $proc.CommandLine) { continue }
        if ($proc.CommandLine.Replace('/', '\').IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $true }
    }
    return $false
}

function Read-Options {
    param([Parameter(Mandatory)][string]$Path)
    $values = [ordered]@{}
    $order = New-Object System.Collections.ArrayList
    foreach ($line in @(Get-Content -LiteralPath $Path)) {
        $colon = $line.IndexOf(':')
        if ($colon -lt 1) { continue }
        $key = $line.Substring(0, $colon)
        $values[$key] = $line.Substring($colon + 1)
        [void]$order.Add($key)
    }
    return [pscustomobject]@{ Values = $values; Order = $order }
}

function Merge-Options {
    param([Parameter(Mandatory)]$Parsed, [Parameter(Mandatory)]$Profile)
    $lines = New-Object System.Collections.ArrayList
    foreach ($key in $Parsed.Order) {
        if ($Profile.Contains($key)) {
            [void]$lines.Add($key + ':' + $Profile[$key])
        } else {
            [void]$lines.Add($key + ':' + $Parsed.Values[$key])
        }
    }
    foreach ($key in $Profile.Keys) {
        if (-not $Parsed.Values.Contains($key)) {
            [void]$lines.Add($key + ':' + $Profile[$key])
        }
    }
    return ((@($lines) -join "`n") + "`n")
}

$instance = Resolve-AgentInstancePath
Assert-AgentInstance -Path $instance
$gameDir = Join-Path $instance 'minecraft'
$optionsPath = Join-Path $gameDir 'options.txt'

if (Test-GameRunning -InstanceDir $instance) {
    throw "the game is running for '$instance'; stop it first (scripts/agent-game.ps1 -Action stop): Minecraft rewrites options.txt on exit"
}

if ($Action -eq 'restore') {
    if (-not (Test-Path -LiteralPath $backupPath)) {
        Write-Output "no saved original in $backupPath; nothing to restore"
        return
    }
    if ($DryRun) {
        Write-Output "dry run, would copy $backupPath back to $optionsPath"
        return
    }
    Copy-Item -LiteralPath $backupPath -Destination $optionsPath -Force
    Remove-Item -LiteralPath $backupPath -Force
    Write-Output "restored $optionsPath from $backupPath"
    return
}

if (-not (Test-Path -LiteralPath $optionsPath)) {
    throw "options.txt not found: $optionsPath (launch the instance once so the game writes its defaults, then apply the profile)"
}

if ($DryRun) {
    Write-Output "dry run, would set in $optionsPath :"
    foreach ($key in $profileValues.Keys) { Write-Output ('  ' + $key + ':' + $profileValues[$key]) }
    if (-not (Test-Path -LiteralPath $backupPath)) {
        Write-Output "dry run, would save the current file to $backupPath"
    }
    return
}

$parsed = Read-Options -Path $optionsPath
$merged = Merge-Options -Parsed $parsed -Profile $profileValues
$before = [IO.File]::ReadAllText($optionsPath)

if ($before -eq $merged) {
    Write-Output "= unchanged $optionsPath (profile already applied)"
    return
}
if (-not (Test-Path -LiteralPath $backupPath)) {
    if (-not (Test-Path -LiteralPath $agentWorkspace)) {
        New-Item -ItemType Directory -Force -Path $agentWorkspace | Out-Null
    }
    [IO.File]::WriteAllText($backupPath, $before, [Text.UTF8Encoding]::new($false))
    Write-Output "+ saved the original to $backupPath"
}
[IO.File]::WriteAllText($optionsPath, $merged, [Text.UTF8Encoding]::new($false))
Write-Output "+ applied the agent profile to $optionsPath (renderDistance 2, simulationDistance 5, fast graphics, minimal particles, 30 fps, muted)"
