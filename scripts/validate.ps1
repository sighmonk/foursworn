[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$failed = 0

$jsonFiles = Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.json' |
    Where-Object { $_.FullName -notmatch '\\tools\\|\\dist\\|\\\.git\\' }

foreach ($file in $jsonFiles) {
    $relative = $file.FullName.Substring($root.Length + 1)
    try {
        Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json | Out-Null
        Write-Output "ok   $relative"
    } catch {
        Write-Output "FAIL $relative : $($_.Exception.Message)"
        $failed++
    }
}

$pwFiles = Get-ChildItem -LiteralPath (Join-Path $root 'mods') -File -Filter '*.pw.toml' -ErrorAction SilentlyContinue
foreach ($file in $pwFiles) {
    $content = Get-Content -LiteralPath $file.FullName -Raw
    if ($content -notmatch '(?m)^\[download\]') {
        Write-Output "FAIL mods\$($file.Name) : missing [download] section"
        $failed++
    }
}
# FancyMenu layouts are a hand-written DSL, so at least catch a truncated file or a
# stray brace before a fresh instance discovers it.
$fancyLayouts = Get-ChildItem -LiteralPath (Join-Path $root 'config\fancymenu\customization') -File -Filter '*.txt' -ErrorAction SilentlyContinue
foreach ($file in $fancyLayouts) {
    $relative = $file.FullName.Substring($root.Length + 1)
    $content = Get-Content -LiteralPath $file.FullName -Raw
    $opens = ([regex]::Matches($content, '\{')).Count
    $closes = ([regex]::Matches($content, '\}')).Count
    if ($content -notmatch '(?m)^type = fancymenu_layout$' -or $opens -ne $closes) {
        Write-Output "FAIL $relative : malformed FancyMenu layout"
        $failed++
    } else {
        Write-Output "ok   $relative"
    }
}

$nbtFiles = Get-ChildItem -LiteralPath (Join-Path $root 'config\paxi\datapacks') -Recurse -File -Filter '*.nbt' |
    Where-Object { $_.FullName -notmatch '\\tools\\|\\dist\\|\\\.git\\' }

foreach ($file in $nbtFiles) {
    $relative = $file.FullName.Substring($root.Length + 1)
    try {
        $magic = @(Get-Content -LiteralPath $file.FullName -AsByteStream -TotalCount 2)
        if ($magic.Count -ne 2 -or $magic[0] -ne 0x1f -or $magic[1] -ne 0x8b) {
            throw 'not a gzip-compressed NBT file'
        }
        Write-Output "ok   $relative"
    } catch {
        Write-Output "FAIL $relative : $($_.Exception.Message)"
        $failed++
    }
}
Write-Output "checked $($jsonFiles.Count) json files, $(@($nbtFiles).Count) nbt files and $($pwFiles.Count) mod metadata files"

# The keybind page is generated from config/defaultoptions/keybindings.txt. Failing here
# means a binding changed without running scripts/generate-keybind-map.ps1.
$keybindMap = Join-Path $root 'scripts\generate-keybind-map.ps1'
if (Test-Path -LiteralPath $keybindMap) {
    try {
        & $keybindMap -Check
        Write-Output 'ok   docs/keybinds.md'
    } catch {
        Write-Output "FAIL keybind map: $($_.Exception.Message)"
        $failed++
    }
} else {
    Write-Output 'FAIL scripts/generate-keybind-map.ps1 is missing'
    $failed++
}

# The skill tree page is generated from config/puffish_skills. Failing here means a
# tree changed without running scripts/generate-skill-trees.ps1.
$skillTrees = Join-Path $root 'scripts\generate-skill-trees.ps1'
if (Test-Path -LiteralPath $skillTrees) {
    try {
        & $skillTrees -Check
        Write-Output 'ok   docs/skills.html'
    } catch {
        Write-Output "FAIL skill trees: $($_.Exception.Message)"
        $failed++
    }
} else {
    Write-Output 'FAIL scripts/generate-skill-trees.ps1 is missing'
    $failed++
}

# Pufferfish skill trees: structural checks beyond JSON parsing (dangling
# connections, missing definitions, roots, layout grid and attribute ids).
$validateSkills = Join-Path $root 'scripts\validate-skills.ps1'
if (Test-Path -LiteralPath $validateSkills) {
    $global:LASTEXITCODE = 0
    & $validateSkills
    if ($LASTEXITCODE -ne 0) {
        Write-Output 'FAIL skill tree structure'
        $failed++
    } else {
        Write-Output 'ok   skill tree structure'
    }
} else {
    Write-Output 'FAIL scripts/validate-skills.ps1 is missing'
    $failed++
}

$packwiz = Join-Path $root 'tools\packwiz.exe'
if (Test-Path -LiteralPath $packwiz) {
    & $packwiz refresh
    if ($LASTEXITCODE -ne 0) { $failed++ }
} else {
    Write-Output 'skip packwiz refresh (run scripts/get-tools.ps1 first)'
}

# index.toml must list every shipped file with a matching hash. CI has no packwiz
# binary, so these checks are what prove there that the index is current.
$indexPath = Join-Path $root 'index.toml'
$indexEntries = @{}
if (Test-Path -LiteralPath $indexPath) {
    $indexText = Get-Content -LiteralPath $indexPath -Raw
    foreach ($block in [regex]::Matches($indexText, '(?s)\[\[files\]\]\s*(.*?)(?=\[\[files\]\]|\z)')) {
        $body = $block.Groups[1].Value
        $file = [regex]::Match($body, '(?m)^file = "(.+)"').Groups[1].Value
        $hash = [regex]::Match($body, '(?m)^hash = "(.+)"').Groups[1].Value
        if ($file -and $hash) { $indexEntries[$file] = $hash }
    }

    foreach ($file in $indexEntries.Keys) {
        $full = Join-Path $root ($file -replace '/', [IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path -LiteralPath $full)) {
            Write-Output "FAIL index.toml lists missing file: $file"
            $failed++
            continue
        }
        $actual = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToLower()
        if ($actual -ne $indexEntries[$file]) {
            Write-Output "FAIL index.toml hash is stale: $file"
            $failed++
        }
    }

    $shipped = @()
    foreach ($dir in @('config', 'mods')) {
        $path = Join-Path $root $dir
        if (Test-Path -LiteralPath $path) {
            $shipped += Get-ChildItem -LiteralPath $path -Recurse -File |
                ForEach-Object { $_.FullName.Substring($root.Length + 1) -replace '\\', '/' }
        }
    }
    foreach ($file in $shipped) {
        if (-not $indexEntries.ContainsKey($file)) {
            Write-Output "FAIL not in index.toml: $file (run packwiz refresh)"
            $failed++
        }
    }

    $packToml = Get-Content -LiteralPath (Join-Path $root 'pack.toml') -Raw
    $packVersion = [regex]::Match($packToml, '(?m)^version = "(.+)"').Groups[1].Value
    $versionFile = Join-Path $root 'config/fancymenu/assets/version.txt'
    if (-not $packVersion) {
        Write-Output 'FAIL pack.toml has no version field'
        $failed++
    } elseif (-not (Test-Path -LiteralPath $versionFile)) {
        Write-Output 'FAIL config/fancymenu/assets/version.txt is missing'
        $failed++
    } elseif ((Get-Content -LiteralPath $versionFile -Raw).Trim() -ne $packVersion) {
        Write-Output "FAIL config/fancymenu/assets/version.txt does not match pack.toml ($packVersion)"
        $failed++
    } else {
        Write-Output "ok   config/fancymenu/assets/version.txt ($packVersion)"
    }

    $indexHash = [regex]::Match($packToml, '(?m)^\[index\][\s\S]*?^hash = "(.+)"').Groups[1].Value
    $actualIndex = (Get-FileHash -LiteralPath $indexPath -Algorithm SHA256).Hash.ToLower()
    if (-not $indexHash) {
        Write-Output 'FAIL pack.toml has no [index] hash'
        $failed++
    } elseif ($indexHash -ne $actualIndex) {
        Write-Output 'FAIL pack.toml [index] hash does not match index.toml'
        $failed++
    }

    Write-Output "checked index.toml ($($indexEntries.Count) files)"

    # Paxi silently ignores a load-order entry whose folder or zip is missing, and a
    # pack that is present but unlisted never loads.
    $loadOrderPath = Join-Path $root 'config/paxi/resourcepack_load_order.json'
    if (Test-Path -LiteralPath $loadOrderPath) {
        $packsRoot = Join-Path $root 'config/paxi/resourcepacks'
        $order = (Get-Content -LiteralPath $loadOrderPath -Raw | ConvertFrom-Json).loadOrder
        $listed = @{}
        foreach ($entry in $order) {
            $listed[$entry] = $true
            if (-not (Test-Path -LiteralPath (Join-Path $packsRoot $entry))) {
                Write-Output "FAIL resourcepack_load_order.json lists a missing pack: $entry"
                $failed++
            }
        }
        if (Test-Path -LiteralPath $packsRoot) {
            foreach ($pack in Get-ChildItem -LiteralPath $packsRoot -Force) {
                if (-not $listed.ContainsKey($pack.Name)) {
                    Write-Output "FAIL resource pack not in load order: $($pack.Name)"
                    $failed++
                }
            }
        }
    }
} else {
    Write-Output 'FAIL index.toml is missing'
    $failed++
}

if ($failed -gt 0) { exit 1 }
