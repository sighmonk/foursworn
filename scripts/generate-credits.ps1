[CmdletBinding()]
param(
    [string]$Output = 'CREDITS.md'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Authors and licences come from the Modrinth API at generation time, so this
# script needs the network and is run by hand; validate.ps1 stays offline.
# CurseForge has no anonymous API for this data, so its mods keep a table below.
# It must match mods/*.pw.toml whenever a CurseForge mod is added or removed.
$curseforge = @{
    '1091339' = @{ name = 'AllTheLeaks (Memory Leak Fix)'; author = 'Uncandango'; license = 'MIT'; slug = 'alltheleaks'; bundled = $true }
    '1492763' = @{ name = "Iron's Lib"; author = 'Iron431'; license = 'All Rights Reserved'; slug = 'irons-lib'; bundled = $false }
    '1751222' = @{ name = 'EndRemastered Eye Config'; author = 'od105'; license = 'MIT'; slug = 'endremastered-eye-config'; bundled = $true }
    '1038018' = @{ name = "Tax' Tree Giant"; author = 'Taknax, Leonxkingx'; license = 'All Rights Reserved, modpacks allowed'; slug = 'tax-tree-giant'; bundled = $true }
}

# Resource packs carried under config/paxi/resourcepacks. Like $curseforge this is a
# hand-kept table, because the licence that matters is "may this be bundled", not
# the SPDX id: the path and the grant are recorded next to each entry.
$resourcepacks = @(
    @{ name = 'Glowing Ender Dragon'; author = 'Eianex'; license = 'MIT'; path = 'config/paxi/resourcepacks/sighmonk-glowing-ender-dragon/'; link = '[Modrinth](https://modrinth.com/resourcepack/glowing-ender-dragon)' }
    @{ name = "Iron's Spells 'n Spellbooks Reimagined"; author = 'Waffy'; license = 'All Rights Reserved, modpack use allowed'; path = 'config/paxi/resourcepacks/sighmonk-irons-spells-reimagined/'; link = '[Modrinth](https://modrinth.com/resourcepack/irons-spells-n-spellbooks-reimagined)' }
    @{ name = 'Stay True'; author = 'haimcyfly'; license = 'All Rights Reserved, modpack use allowed with credit'; path = 'config/paxi/resourcepacks/sighmonk-stay-true.zip'; link = '[CurseForge](https://www.curseforge.com/minecraft/texture-packs/stay-true)' }
    @{ name = 'Stay True Compats Reforged'; author = 'MoCreaturesRemade'; license = 'MIT'; path = 'config/paxi/resourcepacks/sighmonk-stay-true-compats.zip'; link = '[CurseForge](https://www.curseforge.com/minecraft/texture-packs/stay-true-compats)' }
    @{ name = 'BetterVanillaBuilding'; author = 'StefanJ2_'; license = 'All Rights Reserved, author granted modpack permission'; path = 'config/paxi/resourcepacks/sighmonk-better-vanilla-building.zip'; link = '[Modrinth](https://modrinth.com/resourcepack/bettervanillabuilding)' }
    @{ name = 'Vanilla Tweaks (1.21 selection)'; author = 'Vanilla Tweaks'; license = 'Vanilla Tweaks terms, modpack use allowed with credit'; path = 'config/paxi/resourcepacks/sighmonk-vanilla-tweaks.zip'; link = '[vanillatweaks.net](https://vanillatweaks.net/)' }
    @{ name = "Mandala's GUI - Dark mode"; author = 'CesarZorak'; license = 'Apache License 2.0, modpack use allowed with credit'; path = 'config/paxi/resourcepacks/sighmonk-mandalas-gui.zip'; link = '[CurseForge](https://www.curseforge.com/minecraft/texture-packs/mandalas-gui-dark-mode)' }
    @{ name = 'Colourful Containers Dark Mode GUI'; author = 'Kingybu'; license = 'All Rights Reserved, modpack use allowed with credit'; path = 'config/paxi/resourcepacks/sighmonk-colourful-containers-dark.zip'; link = '[Modrinth](https://modrinth.com/resourcepack/colourful-containers-dark-mode-gui)' }
    @{ name = 'Colourful Containers - Modded Dark Mode GUI Compat'; author = 'Nolyoly'; license = 'All Rights Reserved, modpack use allowed'; path = 'config/paxi/resourcepacks/sighmonk-colourful-containers-dark-compat.zip'; link = '[Modrinth](https://modrinth.com/resourcepack/colourful-containers-modded-dark-mode-gui-compat)' }
    @{ name = 'Low On Fire'; author = 'Haikis'; license = 'All Rights Reserved, modpack use allowed'; path = 'config/paxi/resourcepacks/sighmonk-low-on-fire.zip'; link = '[Modrinth](https://modrinth.com/resourcepack/low-on-fire)' }
)

$root = Split-Path -Parent $PSScriptRoot
$headers = @{ 'User-Agent' = 'foursworn-credits/1.0 (https://github.com/sighmonk/foursworn)' }

function Invoke-Modrinth {
    param([Parameter(Mandatory)][string]$Path)

    for ($attempt = 1; $attempt -le 5; $attempt++) {
        try {
            return Invoke-RestMethod -Uri "https://api.modrinth.com/v2$Path" -Headers $headers -TimeoutSec 60
        } catch {
            if ($attempt -eq 5) { throw }
            Start-Sleep -Seconds (3 * $attempt)
        }
    }
}

$mods = foreach ($file in Get-ChildItem -LiteralPath (Join-Path $root 'mods') -File -Filter '*.pw.toml') {
    $content = Get-Content -LiteralPath $file.FullName -Raw
    $name = ([regex]::Match($content, '(?m)^name = "([^"]+)"')).Groups[1].Value
    $modrinth = [regex]::Match($content, 'mod-id = "([^"]+)"')
    $curse = [regex]::Match($content, 'project-id = (\d+)')
    $github = [regex]::Match($content, 'url = "(https://github\.com/[^"]+)"')
    if ($modrinth.Success) {
        [pscustomobject]@{ Name = $name; Source = 'modrinth'; Id = $modrinth.Groups[1].Value }
    } elseif ($curse.Success) {
        [pscustomobject]@{ Name = $name; Source = 'curseforge'; Id = $curse.Groups[1].Value }
    } elseif ($github.Success) {
        [pscustomobject]@{ Name = $name; Source = 'github'; Id = $github.Groups[1].Value }
    } else {
        throw "mods/$($file.Name) has no modrinth, curseforge or github source"
    }
}

$modrinthMods = @($mods | Where-Object Source -eq 'modrinth')
$projects = @()
for ($offset = 0; $offset -lt $modrinthMods.Count; $offset += 100) {
    $chunk = $modrinthMods[$offset..([Math]::Min($offset + 99, $modrinthMods.Count - 1))]
    $ids = ConvertTo-Json -InputObject @($chunk.Id) -Compress
    $projects += Invoke-Modrinth -Path "/projects?ids=$([uri]::EscapeDataString($ids))"
}

$teamCache = @{}
function Get-TeamAuthors {
    param([Parameter(Mandatory)]$Project)

    if (-not $Project.team) { return $null }
    if ($teamCache.ContainsKey($Project.team)) { return $teamCache[$Project.team] }

    $members = Invoke-Modrinth -Path "/team/$($Project.team)/members"
    $authors = ($members |
        Sort-Object { if ($_.role -eq 'Owner') { 0 } else { 1 } }, { $_.user.username } |
        ForEach-Object { $_.user.username }) -join ', '
    Start-Sleep -Milliseconds 250
    # A few teams hide their member list, but search still reports the author.
    if (-not $authors) {
        $facet = [uri]::EscapeDataString("[[`"project_id:$($Project.id)`"]]")
        $hit = (Invoke-Modrinth -Path "/search?facets=$facet&limit=1").hits | Select-Object -First 1
        if ($hit) { $authors = $hit.author }
    }
    $teamCache[$Project.team] = $authors
    return $authors
}

function Format-License {
    param($License)
    if ($License.name) { return $License.name }
    return ($License.id -replace '^LicenseRef-', '' -replace '-', ' ')
}

$rows = foreach ($project in $projects) {
    [pscustomobject]@{
        Name    = $project.title
        Authors = Get-TeamAuthors -Project $project
        License = Format-License -License $project.license
        Link    = "[Modrinth](https://modrinth.com/mod/$($project.slug))"
    }
}

foreach ($mod in ($mods | Where-Object Source -eq 'curseforge')) {
    $meta = $curseforge[$mod.Id]
    if (-not $meta) { throw "CurseForge project $($mod.Id) ($($mod.Name)) is missing from the `$curseforge table" }
    $rows += [pscustomobject]@{
        Name    = $meta.name
        Authors = $meta.author
        License = $meta.license
        Link    = "[CurseForge](https://www.curseforge.com/minecraft/mc-mods/$($meta.slug))"
    }
}

foreach ($mod in ($mods | Where-Object Source -eq 'github')) {
    if ($mod.Id -match '^https://github\.com/sighmonk/Heracles/') {
        $rows += [pscustomobject]@{
            Name    = $mod.Name
            Authors = 'Terrarium Earth (patched build)'
            License = 'MIT'
            Link    = "[GitHub](https://github.com/sighmonk/Heracles/releases)"
        }
    } else {
        $rows += [pscustomobject]@{
            Name    = $mod.Name
            Authors = 'Sighmonk'
            License = 'All Rights Reserved, modpack use allowed'
            Link    = "[GitHub](https://github.com/sighmonk/sighmonk-mods/releases)"
        }
    }
}

function Format-Cell {
    param([string]$Value)
    $Value -replace '\|', '\|'
}

$bundled = @($mods | Where-Object Source -eq 'curseforge' | Where-Object { $curseforge[$_.Id].bundled } |
    ForEach-Object { $curseforge[$_.Id] } | Sort-Object name)

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('# Credits')
$lines.Add('')
$lines.Add("Foursworn ships $($rows.Count) mods. Every one of them is the work of its authors and keeps")
$lines.Add('its own licence; the pack pins versions and links to the official download. The files it')
$lines.Add('carries itself are the CurseForge-only jars listed under [Bundled files](#bundled-files),')
$lines.Add('because a `.mrpack` cannot link to them, and the resource packs listed under')
$lines.Add('[Bundled resource packs](#bundled-resource-packs), which Paxi loads from `config/`.')
$lines.Add('')
$lines.Add('[LICENSE](LICENSE) covers the files authored for this pack, not the mods below.')
$lines.Add('')
$lines.Add('## Mods')
$lines.Add('')
$lines.Add('| Mod | Authors | Licence | Source |')
$lines.Add('| --- | --- | --- | --- |')
foreach ($row in ($rows | Sort-Object Name)) {
    $lines.Add("| $(Format-Cell $row.Name) | $(Format-Cell $row.Authors) | $(Format-Cell $row.License) | $($row.Link) |")
}
$lines.Add('')
$lines.Add('## Bundled files')
$lines.Add('')
$lines.Add('These jars are copied unmodified into `overrides/mods/` of both `.mrpack` files:')
$lines.Add('')
foreach ($meta in $bundled) {
    $lines.Add("- $($meta.name) by $($meta.author) - $($meta.license)")
}
$lines.Add('')
$lines.Add('## Bundled resource packs')
$lines.Add('')
$lines.Add('These packs are copied unmodified into `config/paxi/resourcepacks/` and loaded by Paxi:')
$lines.Add('')
if ($resourcepacks.Count -eq 0) {
    $lines.Add('- none')
} else {
    foreach ($meta in ($resourcepacks | Sort-Object name)) {
        $lines.Add("- $($meta.name) by $($meta.author) - $($meta.license) - $($meta.link) - shipped as ``$($meta.path)``")
    }
}
$lines.Add('')

Set-Content -LiteralPath (Join-Path $root $Output) -Value ($lines -join "`n") -Encoding utf8
Write-Output "wrote $Output ($($rows.Count) mods, $($bundled.Count) bundled, $($resourcepacks.Count) resource packs)"