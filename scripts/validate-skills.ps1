[CmdletBinding()]
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$skillsRoot = Join-Path $Root 'config\puffish_skills'
$failed = 0

function Fail([string]$path, [string]$reason) {
    Write-Output "FAIL $path : $reason"
    $script:failed++
}

function Get-JsonProperty($object, [string]$name) {
    if ($null -eq $object) { return $null }
    if ($object -is [System.Collections.IDictionary]) {
        if ($object.Contains($name)) { return $object[$name] }
        return $null
    }
    $property = $object.PSObject.Properties[$name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Read-JsonFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    try {
        return Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    } catch {
        Fail $path $_.Exception.Message
        return $null
    }
}

function Test-Number($value) {
    return ($value -is [int] -or $value -is [long] -or $value -is [double] -or $value -is [decimal])
}

function Add-Edge([hashtable]$adjacency, [string]$from, [string]$to) {
    if (-not $adjacency.ContainsKey($from)) { $adjacency[$from] = New-Object System.Collections.Generic.List[string] }
    $adjacency[$from].Add($to)
}

# Vanilla 1.21.1 generic attributes. Modded namespaces are allowed as long as the
# identifier is well formed; vanilla ids are held to the real registry list.
$vanillaAttributes = @(
    'armor', 'armor_toughness', 'attack_damage', 'attack_knockback', 'attack_speed',
    'block_break_speed', 'block_interaction_range', 'burning_time', 'camera_distance',
    'entity_interaction_range', 'explosion_knockback_resistance', 'fall_damage_multiplier',
    'flying_speed', 'follow_range', 'gravity', 'jump_strength', 'knockback_resistance',
    'luck', 'max_absorption', 'max_health', 'mining_efficiency', 'movement_speed',
    'oxygen_bonus', 'safe_fall_distance', 'scale', 'sneaking_speed', 'step_height',
    'submerged_mining_speed', 'sweeping_damage_ratio', 'water_movement_efficiency',
    'waypoint_transmission_range'
)

$configPath = Join-Path $skillsRoot 'config.json'
$config = Read-JsonFile $configPath
if ($null -eq $config) {
    if (-not (Test-Path -LiteralPath $configPath)) { Fail $configPath 'file is missing' }
    exit 1
}

$categoryIds = @(Get-JsonProperty $config 'categories')
if ($categoryIds.Count -eq 0) {
    Fail $configPath 'lists no categories'
    exit 1
}

$categoriesRoot = Join-Path $skillsRoot 'categories'

foreach ($categoryIdValue in $categoryIds) {
    $categoryId = [string]$categoryIdValue
    $categoryDir = Join-Path $categoriesRoot $categoryId
    $relativeDir = "config/puffish_skills/categories/$categoryId"
    $failedBefore = $failed

    if ($categoryId -notmatch '^[a-z0-9_-]+$') {
        Fail "config/puffish_skills/categories/$categoryId" 'category id must match [a-z0-9_-]+'
        continue
    }
    if (-not (Test-Path -LiteralPath $categoryDir -PathType Container)) {
        Fail $relativeDir 'folder is missing'
        continue
    }

    $category = $null
    $definitions = $null
    $skills = $null
    $connections = $null
    $filesOk = $true
    foreach ($pair in @(
            @('category.json', 'category'),
            @('definitions.json', 'definitions'),
            @('skills.json', 'skills'),
            @('connections.json', 'connections'))) {
        $path = Join-Path $categoryDir $pair[0]
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Fail "$relativeDir/$($pair[0])" 'file is missing'
            $filesOk = $false
            continue
        }
        $parsed = Read-JsonFile $path
        if ($null -eq $parsed) { $filesOk = $false; continue }
        switch ($pair[1]) {
            'category' { $category = $parsed }
            'definitions' { $definitions = $parsed }
            'skills' { $skills = $parsed }
            'connections' { $connections = $parsed }
        }
    }
    if (-not $filesOk) { continue }

    $skillIds = @{}
    $positions = @{}
    $roots = New-Object System.Collections.Generic.List[string]
    $skillProperties = @($skills.PSObject.Properties)

    foreach ($property in $skillProperties) {
        $skillId = $property.Name
        $placement = $property.Value
        $skillIds[$skillId] = $true

        $definitionId = [string](Get-JsonProperty $placement 'definition')
        if ([string]::IsNullOrEmpty($definitionId)) {
            Fail "$relativeDir/skills.json" "$skillId has no definition"
        } elseif ($null -eq (Get-JsonProperty $definitions $definitionId)) {
            Fail "$relativeDir/skills.json" "$skillId references missing definition $definitionId"
        }

        $x = Get-JsonProperty $placement 'x'
        $y = Get-JsonProperty $placement 'y'
        if (-not (Test-Number $x) -or -not (Test-Number $y)) {
            Fail "$relativeDir/skills.json" "$skillId needs numeric x and y"
        } else {
            $key = "$x,$y"
            if ($positions.ContainsKey($key)) {
                Fail "$relativeDir/skills.json" "$skillId shares position $key with $($positions[$key])"
            } else {
                $positions[$key] = $skillId
            }
        }

        $isRoot = Get-JsonProperty $placement 'root'
        if ($isRoot -eq $true) { $roots.Add($skillId) }
    }

    if ($skillProperties.Count -eq 0) {
        Fail "$relativeDir/skills.json" 'defines no skills'
    }

    # Class trees are offset by 90 px (x=-630, -450, ...), base and subclass trees
    # start on a 180 px boundary. A category must keep one horizontal phase.
    $xValues = @($skillProperties | ForEach-Object { Get-JsonProperty $_.Value 'x' } | Where-Object { Test-Number $_ })
    if ($xValues.Count -gt 0) {
        $phase = (($xValues[0] % 180) + 180) % 180
        if ($phase -ne 0 -and $phase -ne 90) {
            Fail "$relativeDir/skills.json" "x coordinates are off the 90 px tier grid"
        } else {
            foreach ($xValue in $xValues) {
                $valuePhase = (($xValue % 180) + 180) % 180
                if ($valuePhase -ne $phase) {
                    Fail "$relativeDir/skills.json" "x=$xValue does not share the category's 180 px tier phase ($phase)"
                    break
                }
            }
        }
    }

    # Class trees use a 60 px vertical tier step, the dragon tree uses 96 px.
    # Every y in a category must be a multiple of the same accepted step.
    $yValues = @($skillProperties | ForEach-Object { Get-JsonProperty $_.Value 'y' } | Where-Object { Test-Number $_ })
    if ($yValues.Count -gt 0) {
        $step60 = @($yValues | Where-Object { ($_ % 60) -ne 0 }).Count -eq 0
        $step96 = @($yValues | Where-Object { ($_ % 96) -ne 0 }).Count -eq 0
        if (-not $step60 -and -not $step96) {
            Fail "$relativeDir/skills.json" 'y coordinates are not aligned to a 60 px or 96 px tier grid'
        }
    }

    if ($roots.Count -ne 1) {
        Fail "$relativeDir/skills.json" "expected exactly one root skill, found $($roots.Count)"
    }

    $adjacency = @{}
    $connectionProperties = @($connections.PSObject.Properties)
    foreach ($connectionType in $connectionProperties) {
        $connectionGroups = $connectionType.Value
        foreach ($group in @($connectionGroups.PSObject.Properties)) {
            foreach ($pair in @($group.Value)) {
                $values = @($pair)
                if ($values.Count -ne 2) {
                    Fail "$relativeDir/connections.json" "malformed edge in $($connectionType.Name).$($group.Name)"
                    continue
                }
                $from = [string]$values[0]
                $to = [string]$values[1]
                foreach ($endpoint in @($from, $to)) {
                    if (-not $skillIds.ContainsKey($endpoint)) {
                        Fail "$relativeDir/connections.json" "edge $from -> $to references unknown skill $endpoint"
                    }
                }
                Add-Edge $adjacency $from $to
                Add-Edge $adjacency $to $from
            }
        }
    }

    if ($roots.Count -eq 1 -and $skillIds.Count -gt 0) {
        $visited = @{}
        $queue = New-Object System.Collections.Generic.Queue[string]
        $queue.Enqueue($roots[0])
        $visited[$roots[0]] = $true
        while ($queue.Count -gt 0) {
            $current = $queue.Dequeue()
            if ($adjacency.ContainsKey($current)) {
                foreach ($next in $adjacency[$current]) {
                    if (-not $visited.ContainsKey($next)) {
                        $visited[$next] = $true
                        $queue.Enqueue($next)
                    }
                }
            }
        }
        foreach ($skillId in $skillIds.Keys) {
            if (-not $visited.ContainsKey($skillId)) {
                Fail "$relativeDir/skills.json" "$skillId is not reachable from root $($roots[0])"
            }
        }
    }

    $definitionProperties = @($definitions.PSObject.Properties)
    foreach ($definitionProperty in $definitionProperties) {
        $definitionId = $definitionProperty.Name
        $definition = $definitionProperty.Value
        $index = 0
        foreach ($reward in @(Get-JsonProperty $definition 'rewards')) {
            if ($null -eq $reward) { $index++; continue }
            $type = [string](Get-JsonProperty $reward 'type')
            if ($type -eq 'puffish_skills:attribute') {
                $attribute = [string](Get-JsonProperty (Get-JsonProperty $reward 'data') 'attribute')
                if ([string]::IsNullOrEmpty($attribute)) {
                    Fail "$relativeDir/definitions.json" "$definitionId reward $index has no attribute"
                } elseif ($attribute -match '^minecraft:generic\.([a-z0-9_]+)$') {
                    $attributeName = $Matches[1]
                    if ($vanillaAttributes -notcontains $attributeName) {
                        Fail "$relativeDir/definitions.json" "$definitionId uses unknown vanilla attribute $attribute"
                    }
                } elseif ($attribute -like 'minecraft:*') {
                    Fail "$relativeDir/definitions.json" "$definitionId uses non-generic vanilla attribute $attribute"
                } elseif ($attribute -notmatch '^[a-z0-9_.-]+:[a-z0-9_./-]+$') {
                    Fail "$relativeDir/definitions.json" "$definitionId uses malformed attribute id $attribute"
                }
            }
            $index++
        }
    }

    if ($failed -eq $failedBefore) {
        Write-Output "ok   $relativeDir"
    }
}

if ($failed -gt 0) {
    Write-Output "skill tree validation failed ($failed problem(s))"
    exit 1
}

Write-Output "checked $($categoryIds.Count) skill tree categories"
