[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('list', 'adopt', 'use', 'delete')]
    [string]$Action,

    [string]$Name = '',
    [string]$Source = '',
    [string]$SaveName = '',
    [string]$InstancePath = '',
    [switch]$Force,
    [switch]$DryRun
)

# Reusable test worlds: templates live in the gitignored .agent\worlds\<name> and are
# copied into the marked agent instance saves as Agent-<name>, so a test enters a
# prepared world instead of generating terrain. Adopt a world the headless server
# created with scripts/agent-server.ps1, then launch with agent-game.ps1 -World
# "Agent-<name>".
#
#   .\scripts\agent-world.ps1 -Action adopt -Name smoke -Source .\.agent\server\smoke
#   .\scripts\agent-world.ps1 -Action list
#   .\scripts\agent-world.ps1 -Action use -Name smoke
#   .\scripts\agent-world.ps1 -Action delete -Name smoke

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$worldsDir = Join-Path $root '.agent\worlds'
$markerName = '.foursworn-agent'

function Resolve-AgentInstancePath {
    if ($InstancePath) { return [IO.Path]::GetFullPath($InstancePath).TrimEnd('\', '/') }
    if ($env:FOURSWORN_AGENT_INSTANCE) { return [IO.Path]::GetFullPath($env:FOURSWORN_AGENT_INSTANCE).TrimEnd('\', '/') }
    return (Join-Path $env:APPDATA 'PrismLauncher\instances\Foursworn Agent')
}

function Assert-AgentInstance {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path -LiteralPath (Join-Path $Path $markerName)) { return }
    throw "refusing to touch '$Path': it is not an agent instance (missing $markerName)."
}

function Assert-WorldName {
    param([Parameter(Mandatory)][string]$Value, [Parameter(Mandatory)][string]$Label)
    if ($Value -notmatch '^[A-Za-z0-9_.-]+$') {
        throw "invalid $Label '$Value' (letters, digits, dot, dash, underscore)"
    }
}

function Get-FolderSizeMB {
    param([Parameter(Mandatory)][string]$Path)
    $total = (Get-ChildItem -LiteralPath $Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    if (-not $total) { return 0 }
    return [Math]::Round($total / 1MB, 1)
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

if ($Action -eq 'list') {
    $templates = @()
    if (Test-Path -LiteralPath $worldsDir) {
        $templates = @(Get-ChildItem -LiteralPath $worldsDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name)
    }
    if ($templates.Count -eq 0) {
        Write-Output "no world templates in $worldsDir (adopt one with -Action adopt -Name <name> -Source <world folder>)"
    } else {
        foreach ($template in $templates) {
            Write-Output ("{0}  {1} MB  saved {2}" -f $template.Name, (Get-FolderSizeMB -Path $template.FullName), $template.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
        }
    }
    $instance = Resolve-AgentInstancePath
    if (Test-Path -LiteralPath (Join-Path $instance $markerName)) {
        $savesDir = Join-Path $instance 'minecraft\saves'
        $saves = @()
        if (Test-Path -LiteralPath $savesDir) {
            $saves = @(Get-ChildItem -LiteralPath $savesDir -Directory -Filter 'Agent-*' -ErrorAction SilentlyContinue | Sort-Object Name)
        }
        if ($saves.Count -eq 0) {
            Write-Output 'agent instance saves: none (use -Action use -Name <template>)'
        } else {
            foreach ($save in $saves) {
                Write-Output ("save {0}  {1} MB" -f $save.Name, (Get-FolderSizeMB -Path $save.FullName))
            }
        }
    }
    return
}

if (-not $Name) { throw "-Action $Action needs -Name <template>." }
Assert-WorldName -Value $Name -Label 'template name'
$templateDir = Join-Path $worldsDir $Name

if ($Action -eq 'adopt') {
    if (-not $Source) { throw '-Action adopt needs -Source <world folder>.' }
    $sourceDir = [IO.Path]::GetFullPath($Source).TrimEnd('\', '/')
    if (-not (Test-Path -LiteralPath (Join-Path $sourceDir 'level.dat'))) {
        throw "not a world folder (no level.dat): $sourceDir"
    }
    if (-not (Test-Path -LiteralPath $worldsDir)) {
        if (-not $DryRun) { New-Item -ItemType Directory -Force -Path $worldsDir | Out-Null }
    }
    if (Test-Path -LiteralPath $templateDir) {
        if (-not $Force) { throw "template '$Name' already exists: $templateDir (pass -Force to replace it)" }
        if ($DryRun) {
            Write-Output "dry run, would replace template $templateDir with a copy of $sourceDir"
            return
        }
        Remove-Item -LiteralPath $templateDir -Recurse -Force
    }
    if ($DryRun) {
        Write-Output "dry run, would copy $sourceDir to $templateDir"
        return
    }
    Copy-Item -LiteralPath $sourceDir -Destination $templateDir -Recurse
    Write-Output "+ adopted $sourceDir -> $templateDir ($(Get-FolderSizeMB -Path $templateDir) MB)"
    return
}

if ($Action -eq 'delete') {
    if (-not (Test-Path -LiteralPath $templateDir)) { throw "template '$Name' does not exist: $templateDir" }
    if ($DryRun) {
        Write-Output "dry run, would delete $templateDir"
        return
    }
    Remove-Item -LiteralPath $templateDir -Recurse -Force
    Write-Output "removed $templateDir"
    return
}

if ($Action -eq 'use') {
    if (-not (Test-Path -LiteralPath (Join-Path $templateDir 'level.dat'))) {
        throw "template '$Name' does not exist or has no level.dat: $templateDir"
    }
    $instance = Resolve-AgentInstancePath
    Assert-AgentInstance -Path $instance
    if (Test-GameRunning -InstanceDir $instance) {
        throw "the game is running for '$instance'; stop it first (scripts/agent-game.ps1 -Action stop)"
    }
    $save = $SaveName
    if (-not $save) { $save = "Agent-$Name" }
    Assert-WorldName -Value $save -Label 'save name'
    $savesDir = Join-Path $instance 'minecraft\saves'
    $targetDir = Join-Path $savesDir $save
    if (Test-Path -LiteralPath $targetDir) {
        if (-not $Force) { throw "save '$save' already exists: $targetDir (pass -Force to replace it)" }
        if ($DryRun) {
            Write-Output "dry run, would replace save $targetDir with a copy of $templateDir"
            return
        }
        Remove-Item -LiteralPath $targetDir -Recurse -Force
    }
    if ($DryRun) {
        Write-Output "dry run, would copy $templateDir to $targetDir"
        return
    }
    if (-not (Test-Path -LiteralPath $savesDir)) { New-Item -ItemType Directory -Force -Path $savesDir | Out-Null }
    Copy-Item -LiteralPath $templateDir -Destination $targetDir -Recurse
    Write-Output "+ copied $templateDir -> $targetDir ($(Get-FolderSizeMB -Path $targetDir) MB)"
    Write-Output "launch with: .\scripts\agent-game.ps1 -Action launch -World `"$save`""
    return
}
