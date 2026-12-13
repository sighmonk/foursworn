[CmdletBinding()]
param(
    [switch]$Enable,
    [switch]$Disable
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Enable -eq $Disable) {
    throw 'Pick exactly one of -Enable or -Disable.'
}

$root = Split-Path -Parent $PSScriptRoot
$wip = Join-Path $root 'wip'
$staged = Join-Path $wip 'playtest'

# Files that exist in two variants: the WIP original lives in wip/, the playtest
# version lives at the normal path while the playtest is enabled.
$variants = @(
    'config/heracles/quests/bosses/bosses_ritual.json',
    'config/heracles/quests/bosses/bosses_final_dragon.json',
    'config/heracles/quests/bosses/bosses_final_dragon_repeat.json'
)

# Files that only exist in the WIP state.
$wipOnly = @(
    'config/boss_checklist/override/bosses.json',
    'config/boss_checklist/override/en_us.json',
    'config/boss_checklist/override/server_bosses_ids.json',
    'config/fiw_bosses/bosses/sighmonk_apocalypse_blue.json',
    'config/fiw_bosses/bosses/sighmonk_apocalypse_green.json',
    'config/fiw_bosses/bosses/sighmonk_apocalypse_purple.json',
    'config/fiw_bosses/bosses/sighmonk_apocalypse_red.json',
    'config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json',
    'kubejs/assets/kubejs/lang/en_us.json',
    'kubejs/assets/kubejs/models/item/apocalypse_core_blue.json',
    'kubejs/assets/kubejs/models/item/apocalypse_core_green.json',
    'kubejs/assets/kubejs/models/item/apocalypse_core_purple.json',
    'kubejs/assets/kubejs/models/item/apocalypse_core_red.json',
    'kubejs/assets/kubejs/models/item/apocalypse_sigil_blue.json',
    'kubejs/assets/kubejs/models/item/apocalypse_sigil_green.json',
    'kubejs/assets/kubejs/models/item/apocalypse_sigil_purple.json',
    'kubejs/assets/kubejs/models/item/apocalypse_sigil_red.json',
    'kubejs/assets/kubejs/textures/item/apocalypse_core_blue.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_core_green.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_core_purple.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_core_red.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_sigil_blue.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_sigil_green.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_sigil_purple.png',
    'kubejs/assets/kubejs/textures/item/apocalypse_sigil_red.png',
    'kubejs/server_scripts/sighmonk_apocalypse.js',
    'kubejs/startup_scripts/sighmonk_apocalypse_items.js'
)

# Files that only exist in the playtest state.
$playtestOnly = @(
    'config/fiw_bosses/bosses/playtest_reborn_shim.json',
    'kubejs/server_scripts/sighmonk_playtest.js'
)

function Move-File {
    param(
        [Parameter(Mandatory)] [string]$From,
        [Parameter(Mandatory)] [string]$To
    )

    if (-not (Test-Path -LiteralPath $From)) {
        throw "missing file: $From"
    }
    $parent = Split-Path -Parent $To
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    Move-Item -LiteralPath $From -Destination $To -Force
}

$enabled = Test-Path -LiteralPath (Join-Path $root 'kubejs/server_scripts/sighmonk_playtest.js')

if ($Enable -and $enabled) {
    Write-Output 'playtest mode is already enabled'
    return
}
if ($Disable -and -not $enabled) {
    Write-Output 'playtest mode is already disabled'
    return
}

if ($Disable) {
    foreach ($file in $variants) {
        Move-File -From (Join-Path $root $file) -To (Join-Path $staged $file)
        Move-File -From (Join-Path $wip $file) -To (Join-Path $root $file)
    }
    foreach ($file in $wipOnly) {
        Move-File -From (Join-Path $wip $file) -To (Join-Path $root $file)
    }
    foreach ($file in $playtestOnly) {
        Move-File -From (Join-Path $root $file) -To (Join-Path $staged $file)
    }
    Write-Output 'playtest mode disabled: custom apocalypse bosses, the reborn dragon and their quests are live again'
} else {
    foreach ($file in $variants) {
        Move-File -From (Join-Path $root $file) -To (Join-Path $wip $file)
        Move-File -From (Join-Path $staged $file) -To (Join-Path $root $file)
    }
    foreach ($file in $wipOnly) {
        Move-File -From (Join-Path $root $file) -To (Join-Path $wip $file)
    }
    foreach ($file in $playtestOnly) {
        Move-File -From (Join-Path $staged $file) -To (Join-Path $root $file)
    }
    Write-Output 'playtest mode enabled: trophy recipes and the buffed vanilla dragon replace the custom fights'
}

$empty = Get-ChildItem -LiteralPath $staged -Recurse -Directory -ErrorAction SilentlyContinue |
    Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force) }
foreach ($directory in $empty) {
    Remove-Item -LiteralPath $directory.FullName -Force
}

& (Join-Path $PSScriptRoot 'validate.ps1')
if ($LASTEXITCODE -ne 0) {
    throw 'validation failed after switching the playtest mode'
}

if ($Disable) {
    Write-Output 'In every existing world run /function endfight:config/setup_config once, so the ordinary dragon returns to 500 health.'
} else {
    Write-Output 'Players need a new world or a fresh instance: removed playtest items leave dead stacks in an old save.'
}
Write-Output 'Review the changes, then commit them as the repository owner.'
