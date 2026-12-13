[CmdletBinding()]
param(
    [switch]$Check
)

# Renders every Pufferfish Skills v3 category to one self-contained docs page.
# Cross-tree gates are derived from the puffish_skills:command rewards, so the
# combined tree follows the JSON instead of a hand-maintained layout.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$skillsRoot = Join-Path $root 'config\puffish_skills'
$configPath = Join-Path $skillsRoot 'config.json'
$htmlPath = Join-Path $root 'docs\skills.html'

# GitHub serves a committed .html file as source, so the rendered page is linked through
# raw.githack, which serves the same file from this repository with the HTML content type.
# The page itself links back here, so a reader who lands on the rendered copy can find
# the JSON it came from.
$repoUrl = 'https://github.com/sighmonk/foursworn'

# Node cards are 168x76 and centred on their point, so layout bounds must budget for
# half a card on each side.
$nodeHalfWidth = 84.0
$nodeHalfHeight = 38.0
$rowGap = 220.0
$rowStep = 300.0

if (-not (Test-Path -LiteralPath (Split-Path -Parent $htmlPath))) {
    throw "missing $(Split-Path -Parent $htmlPath)"
}

function Get-JsonProperty($object, [string]$name) {
    if ($null -eq $object) {
        return $null
    }
    if ($object -is [System.Collections.IDictionary]) {
        if ($object.Contains($name)) { return $object[$name] }
        return $null
    }
    $property = $object.PSObject.Properties[$name]
    if ($null -eq $property) {
        return $null
    }
    return $property.Value
}

function Get-JsonText($value) {
    if ($null -eq $value) { return '' }
    if ($value -is [string]) { return $value }
    $text = [string](Get-JsonProperty $value 'text')
    foreach ($part in @(Get-JsonProperty $value 'extra')) {
        if ($null -ne $part) { $text += Get-JsonText $part }
    }
    return $text
}

function Read-JsonFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "missing $path"
    }
    return Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
}

$config = Read-JsonFile $configPath
$categoryIds = @(Get-JsonProperty $config 'categories' | ForEach-Object { [string]$_ })
if ($categoryIds.Count -eq 0) {
    throw 'config/puffish_skills/config.json lists no categories'
}

$palette = @{
    'base'                = '#f59e0b'
    'dragon'              = '#0ea5e9'
    'melee'               = '#ef4444'
    'melee_skirmisher'    = '#fb7185'
    'melee_juggernaut'    = '#b91c1c'
    'ranger'              = '#22c55e'
    'ranger_gunner'       = '#4ade80'
    'ranger_marksman'     = '#15803d'
    'summoner'            = '#3b82f6'
    'summoner_fighter'    = '#60a5fa'
    'summoner_artillery'  = '#1d4ed8'
    'arcanist'            = '#a855f7'
    'arcanist_spellslinger' = '#c084fc'
    'arcanist_archmage'   = '#7e22ce'
}
$fallbackPalette = @('#e879f9', '#2dd4bf', '#fbbf24', '#f472b6', '#94a3b8')

$categories = @{}
$skills = [ordered]@{}
$categorySkillIds = @{}
$positions = @{}
$localEdges = @{}
$gateTargets = @{}
$exclusiveNeighbours = @{}
$nodesByCategory = @{}
$gateEdgeList = New-Object System.Collections.Generic.List[object]
$hints = New-Object System.Collections.Generic.List[string]

$order = 0
foreach ($categoryId in $categoryIds) {
    $categoryDir = Join-Path $skillsRoot ('categories\' + $categoryId)
    if (-not (Test-Path -LiteralPath $categoryDir)) {
        throw "config.json lists $categoryId but config/puffish_skills/categories/$categoryId is missing"
    }

    $categoryJson = Read-JsonFile (Join-Path $categoryDir 'category.json')
    $skillsJson = Read-JsonFile (Join-Path $categoryDir 'skills.json')
    $definitions = Read-JsonFile (Join-Path $categoryDir 'definitions.json')
    $connections = Read-JsonFile (Join-Path $categoryDir 'connections.json')

    $icon = Get-JsonProperty $categoryJson 'icon'
    $iconItem = ''
    if ($null -ne $icon) {
        $iconItem = [string](Get-JsonProperty (Get-JsonProperty $icon 'data') 'item')
    }

    $color = $fallbackPalette[$order % $fallbackPalette.Count]
    if ($palette.ContainsKey($categoryId)) {
        $color = $palette[$categoryId]
    }

    $categories[$categoryId] = [ordered]@{
        id             = $categoryId
        title          = [string](Get-JsonProperty $categoryJson 'title')
        description    = Get-JsonText (Get-JsonProperty $categoryJson 'description')
        icon           = $iconItem
        color          = $color
        startingPoints = [int](Get-JsonProperty $categoryJson 'starting_points')
        spentLimit     = [int](Get-JsonProperty $categoryJson 'spent_points_limit')
        order          = $order
        parent         = $null
    }
    $order++

    $categorySkillIds[$categoryId] = New-Object System.Collections.Generic.List[string]
    $positions[$categoryId] = New-Object System.Collections.Generic.List[object]
    $localEdges[$categoryId] = New-Object System.Collections.Generic.List[object]
    $gateTargets[$categoryId] = New-Object System.Collections.Generic.List[string]
    $nodesByCategory[$categoryId] = New-Object System.Collections.Generic.List[string]

    $definitionNames = @($definitions.PSObject.Properties.Name)

    foreach ($property in @($skillsJson.PSObject.Properties)) {
        $skillId = $property.Name
        $placement = $property.Value
        $definitionId = [string](Get-JsonProperty $placement 'definition')
        if ($definitionNames -notcontains $definitionId) {
            $hints.Add("$categoryId/$skillId has no definition $definitionId in definitions.json")
            continue
        }
        $definition = Get-JsonProperty $definitions $definitionId

        $rewards = @()
        $gateTarget = $null
        $gatePoints = 0
        foreach ($reward in @(Get-JsonProperty $definition 'rewards')) {
            if ($null -eq $reward) { continue }
            $type = [string](Get-JsonProperty $reward 'type')
            $data = Get-JsonProperty $reward 'data'
            if ($type -eq 'puffish_skills:attribute') {
                $rewards += [ordered]@{
                    kind      = 'attribute'
                    attribute = [string](Get-JsonProperty $data 'attribute')
                    value     = Get-JsonProperty $data 'value'
                    operation = [string](Get-JsonProperty $data 'operation')
                }
            } elseif ($type -eq 'puffish_skills:command') {
                $rawCommand = [string](Get-JsonProperty $data 'command')
                $unlockCommand = [string](Get-JsonProperty $data 'unlock_command')
                $lockCommand = [string](Get-JsonProperty $data 'lock_command')
                $unlockCategory = $null
                $unlockPoints = $null
                if ($unlockCommand -match 'points set @s (?<category>[A-Za-z0-9_]+) (?<points>\d+)') {
                    $unlockCategory = $Matches['category']
                    $unlockPoints = [int]$Matches['points']
                } elseif ($unlockCommand -match 'tag @s add sighmonk_class_(?<category>[A-Za-z0-9_]+)') {
                    $unlockCategory = $Matches['category']
                    $unlockPoints = 0
                } elseif ($unlockCommand -match 'tag @s add sighmonk_tree_(?<category>[A-Za-z0-9_]+)') {
                    $unlockCategory = $Matches['category']
                    $unlockPoints = 0
                }
                $flag = $null
                if ($rawCommand -match '^heracles dummy (?<flag>\S+)\s*$') {
                    $flag = $Matches['flag']
                }
                if ($unlockCategory -and $categoryIds -notcontains $unlockCategory) {
                    $hints.Add("$categoryId/$skillId unlocks unknown category $unlockCategory")
                }
                if ($unlockCategory -and $categoryIds -contains $unlockCategory) {
                    $gateTarget = $unlockCategory
                    $gatePoints = $unlockPoints
                }
                $rewards += [ordered]@{
                    kind           = 'command'
                    raw            = $rawCommand
                    flag           = $flag
                    unlockCategory = $unlockCategory
                    unlockPoints   = $unlockPoints
                    lockCommand    = $lockCommand
                }
            } else {
                $rewards += [ordered]@{
                    kind = 'other'
                    type = $type
                }
            }
        }

        $definitionIcon = Get-JsonProperty $definition 'icon'
        $definitionIconItem = ''
        if ($null -ne $definitionIcon) {
            $definitionIconItem = [string](Get-JsonProperty (Get-JsonProperty $definitionIcon 'data') 'item')
        }

        $skillKey = "$categoryId/$skillId"
        $skills[$skillKey] = [ordered]@{
            title       = [string](Get-JsonProperty $definition 'title')
            description = Get-JsonText (Get-JsonProperty $definition 'description')
            cost        = [int](Get-JsonProperty $definition 'cost')
            required    = [int](Get-JsonProperty $definition 'required_spent_points')
            icon        = $definitionIconItem
            rewards     = $rewards
            exclusive   = @()
        }

        $x = [double](Get-JsonProperty $placement 'x')
        $y = [double](Get-JsonProperty $placement 'y')
        $isRoot = [bool](Get-JsonProperty $placement 'root')
        $categorySkillIds[$categoryId].Add($skillId)
        $nodesByCategory[$categoryId].Add($skillKey)
        $positions[$categoryId].Add([ordered]@{ id = $skillId; key = $skillKey; x = $x; y = $y; root = $isRoot })

        if ($gateTarget) {
            if (-not $gateTargets[$categoryId].Contains($gateTarget)) {
                $gateTargets[$categoryId].Add($gateTarget)
            }
        }
    }

    $seenPairs = @{}
    foreach ($groupName in @('normal', 'exclusive')) {
        $group = Get-JsonProperty $connections $groupName
        if ($null -eq $group) { continue }
        foreach ($direction in @('bidirectional', 'one_way')) {
            foreach ($pair in @(Get-JsonProperty $group $direction)) {
                if ($null -eq $pair) { continue }
                $ids = @($pair)
                if ($ids.Count -lt 2) { continue }
                $fromKey = "$categoryId/$($ids[0])"
                $toKey = "$categoryId/$($ids[1])"
                foreach ($endpoint in @($fromKey, $toKey)) {
                    if (-not $skills.Contains($endpoint)) {
                        $hints.Add("$categoryId connections.json points at missing skill $endpoint")
                    }
                }
                if (-not $skills.Contains($fromKey) -or -not $skills.Contains($toKey)) { continue }
                $sortedPair = @($fromKey, $toKey) | Sort-Object
                $pairKey = '{0}|{1}|{2}' -f $groupName, $sortedPair[0], $sortedPair[1]
                if ($seenPairs.ContainsKey($pairKey)) { continue }
                $seenPairs[$pairKey] = $true
                $localEdges[$categoryId].Add([ordered]@{ from = $fromKey; to = $toKey; type = $groupName })
                if ($groupName -eq 'exclusive') {
                    if (-not $exclusiveNeighbours.ContainsKey($fromKey)) { $exclusiveNeighbours[$fromKey] = New-Object System.Collections.Generic.List[string] }
                    if (-not $exclusiveNeighbours.ContainsKey($toKey)) { $exclusiveNeighbours[$toKey] = New-Object System.Collections.Generic.List[string] }
                    $exclusiveNeighbours[$fromKey].Add($toKey)
                    $exclusiveNeighbours[$toKey].Add($fromKey)
                }
            }
        }
    }
}

foreach ($skillKey in $exclusiveNeighbours.Keys) {
    if ($skills.Contains($skillKey)) {
        $sortedExclusive = [string[]]@($exclusiveNeighbours[$skillKey])
        [Array]::Sort($sortedExclusive, [System.StringComparer]::Ordinal)
        $skills[$skillKey].exclusive = @($sortedExclusive)
    }
}

$roots = @{}
foreach ($categoryId in $categoryIds) {
    $rootSkill = $null
    foreach ($position in $positions[$categoryId]) {
        if ($position.root) { $rootSkill = $position.id; break }
    }
    if (-not $rootSkill) {
        $hints.Add("$categoryId has no skill marked root")
        if ($categorySkillIds[$categoryId].Count -gt 0) {
            $rootSkill = $categorySkillIds[$categoryId][0]
        }
    }
    $roots[$categoryId] = $rootSkill
}

$gateEdges = @{}
foreach ($categoryId in $categoryIds) {
    foreach ($targetCategory in $gateTargets[$categoryId]) {
        if (-not $categories.ContainsKey($targetCategory)) { continue }
        $rootSkill = $roots[$targetCategory]
        if (-not $rootSkill) { continue }
        foreach ($skillKey in $nodesByCategory[$categoryId]) {
            foreach ($reward in $skills[$skillKey].rewards) {
                if ($reward.kind -ne 'command') { continue }
                if ($reward.unlockCategory -ne $targetCategory) { continue }
                $edgeKey = $skillKey + '->' + "$targetCategory/$rootSkill"
                if (-not $gateEdges.ContainsKey($edgeKey)) {
                    $gateEdge = [ordered]@{ from = $skillKey; to = "$targetCategory/$rootSkill"; type = 'gate' }
                    $gateEdges[$edgeKey] = $gateEdge
                    $gateEdgeList.Add($gateEdge)
                }
            }
        }
    }
}

function Get-CategoryBounds([string]$categoryId) {
    $minX = [double]::PositiveInfinity
    $maxX = [double]::NegativeInfinity
    $minY = [double]::PositiveInfinity
    $maxY = [double]::NegativeInfinity
    foreach ($position in $positions[$categoryId]) {
        if ($position.x -lt $minX) { $minX = $position.x }
        if ($position.x -gt $maxX) { $maxX = $position.x }
        if ($position.y -lt $minY) { $minY = $position.y }
        if ($position.y -gt $maxY) { $maxY = $position.y }
    }
    if ($minX -eq [double]::PositiveInfinity) {
        $minX = 0; $maxX = 0; $minY = 0; $maxY = 0
    }
    $minX -= $nodeHalfWidth
    $maxX += $nodeHalfWidth
    $minY -= $nodeHalfHeight
    $maxY += $nodeHalfHeight
    return @{
        minX   = $minX
        maxX   = $maxX
        minY   = $minY
        maxY   = $maxY
        width  = $maxX - $minX
        height = $maxY - $minY
    }
}

$baseCategory = 'base'
if (-not $categories.ContainsKey($baseCategory)) {
    $baseCategory = $categoryIds[0]
}

$placed = @{}

# Top-level trees that no gate opens. The dragon currency tree shares row 0 with the
# base tree; Place-Row packs both and everything below them.
$extraRoots = @()
foreach ($candidate in @('dragon')) {
    if ($categories.ContainsKey($candidate) -and $candidate -ne $baseCategory) {
        $extraRoots += $candidate
    }
}


function Place-Row([string[]]$rowIds, [double]$rowY) {
    if ($rowIds.Count -eq 0) { return }
    $boundsById = @{}
    $blockWidth = 0.0
    foreach ($child in $rowIds) {
        $boundsById[$child] = Get-CategoryBounds $child
        $blockWidth += $boundsById[$child].width
    }
    $blockWidth += $rowGap * ($rowIds.Count - 1)

    $cursor = -($blockWidth / 2)
    foreach ($child in $rowIds) {
        $bounds = $boundsById[$child]
        $offsetX = $cursor - $bounds.minX
        $offsetY = $rowY - $bounds.minY
        $placed[$child] = @{
            offsetX = $offsetX
            offsetY = $offsetY
            width   = $bounds.width
            minX    = $bounds.minX + $offsetX
            maxX    = $bounds.maxX + $offsetX
            minY    = $bounds.minY + $offsetY
            maxY    = $bounds.maxY + $offsetY
            centerX = (($bounds.minX + $offsetX) + ($bounds.maxX + $offsetX)) / 2
            centerY = (($bounds.minY + $offsetY) + ($bounds.maxY + $offsetY)) / 2
        }
        $cursor += $bounds.width + $rowGap
    }
}

# Depth in the gate hierarchy: base and the standalone dragon tree share row 0, a class
# is one row below the dragon gates, a subclass one row below its class. Rows are packed
# left to right as a whole, so a wide subclass tree can never overlap its neighbour.
$depthOf = @{}
$depthOf[$baseCategory] = 0
foreach ($extra in $extraRoots) { $depthOf[$extra] = 0 }
$queue = New-Object System.Collections.Generic.Queue[string]
$queue.Enqueue($baseCategory)
foreach ($extra in $extraRoots) { $queue.Enqueue($extra) }
while ($queue.Count -gt 0) {
    $current = $queue.Dequeue()
    foreach ($target in $gateTargets[$current]) {
        if ($depthOf.ContainsKey($target)) { continue }
        if (-not $categories.ContainsKey($target)) { continue }
        $depthOf[$target] = $depthOf[$current] + 1
        $categories[$target].parent = $current
        $queue.Enqueue($target)
    }
}

$rowsByDepth = @{}
foreach ($categoryId in $categoryIds) {
    if (-not $depthOf.ContainsKey($categoryId)) { continue }
    $depth = $depthOf[$categoryId]
    if (-not $rowsByDepth.ContainsKey($depth)) { $rowsByDepth[$depth] = @() }
    $rowsByDepth[$depth] += $categoryId
}

$rowY = 0.0
$maxPerRow = 4
foreach ($depth in @($rowsByDepth.Keys | Sort-Object)) {
    $rowIds = @($rowsByDepth[$depth] | Sort-Object { $categories[$_].order })
    for ($start = 0; $start -lt $rowIds.Count; $start += $maxPerRow) {
        $last = [Math]::Min($start + $maxPerRow - 1, $rowIds.Count - 1)
        $chunk = @($rowIds[$start..$last])
        Place-Row $chunk $rowY
        $rowHeight = 0.0
        foreach ($categoryId in $chunk) {
            if ($placed[$categoryId].maxY - $rowY -gt $rowHeight) {
                $rowHeight = $placed[$categoryId].maxY - $rowY
            }
        }
        $rowY += $rowHeight + $rowStep
    }
}

$orphans = @()
foreach ($categoryId in $categoryIds) {
    if (-not $placed.ContainsKey($categoryId)) {
        $orphans += $categoryId
    }
}
if ($orphans.Count -gt 0) {
    $hints.Add('not reachable from a gate, placed in a separate row: ' + ($orphans -join ', '))
    $blockWidth = 0.0
    foreach ($orphan in $orphans) { $blockWidth += (Get-CategoryBounds $orphan).width }
    $blockWidth += 160.0 * ($orphans.Count - 1)
    $bottom = 0.0
    foreach ($placedCategory in $placed.Values) {
        if ($placedCategory.maxY -gt $bottom) { $bottom = $placedCategory.maxY }
    }
    $rowY = $bottom + 240.0
    $cursor = -(($blockWidth) / 2)
    foreach ($orphan in $orphans) {
        $bounds = Get-CategoryBounds $orphan
        $offsetX = $cursor - $bounds.minX
        $offsetY = $rowY - $bounds.minY
        $placed[$orphan] = @{
            offsetX = $offsetX
            offsetY = $offsetY
            width   = $bounds.width
            minX    = $bounds.minX + $offsetX
            maxX    = $bounds.maxX + $offsetX
            minY    = $bounds.minY + $offsetY
            maxY    = $bounds.maxY + $offsetY
            centerX = (($bounds.minX + $offsetX) + ($bounds.maxX + $offsetX)) / 2
            centerY = (($bounds.minY + $offsetY) + ($bounds.maxY + $offsetY)) / 2
        }
        $cursor += $bounds.width + 160.0
    }
}

$allMinX = [double]::PositiveInfinity
$allMaxX = [double]::NegativeInfinity
$allMinY = [double]::PositiveInfinity
$allMaxY = [double]::NegativeInfinity
foreach ($placedCategory in $placed.Values) {
    if ($placedCategory.minX -lt $allMinX) { $allMinX = $placedCategory.minX }
    if ($placedCategory.maxX -gt $allMaxX) { $allMaxX = $placedCategory.maxX }
    if ($placedCategory.minY -lt $allMinY) { $allMinY = $placedCategory.minY }
    if ($placedCategory.maxY -gt $allMaxY) { $allMaxY = $placedCategory.maxY }
}

$allPadding = 140.0
$allShiftX = -$allMinX + $allPadding
$allShiftY = -$allMinY + $allPadding

$allNodes = @()
foreach ($categoryId in $categoryIds) {
    $offset = $placed[$categoryId]
    foreach ($position in $positions[$categoryId]) {
        $x = $position.x + $offset.offsetX + $allShiftX
        $y = $position.y + $offset.offsetY + $allShiftY
        $allNodes += [ordered]@{
            key  = $position.key
            cat  = $categoryId
            x    = [int][math]::Round($x, 0)
            y    = [int][math]::Round($y, 0)
            root = [bool]$position.root
            cost = [int]$skills[$position.key].cost
        }
    }
}

$allEdges = @()
foreach ($categoryId in $categoryIds) {
    foreach ($edge in $localEdges[$categoryId]) {
        $allEdges += $edge
    }
}
foreach ($edge in $gateEdgeList) {
    $allEdges += $edge
}

$noteHalfWidth = 170.0
$noteHalfHeight = 62.0

$views = @()
$views += [ordered]@{
    id          = 'all'
    title       = 'All trees'
    description = 'Adventurer and Draconic Legacy at the top; the dragon gates open classes, and each class tree opens its two subclasses. Dashed amber lines are gate skills that open another tree.'
    width       = [int][math]::Round(($allMaxX - $allMinX) + 2 * $allPadding, 0)
    height      = [int][math]::Round(($allMaxY - $allMinY) + 2 * $allPadding, 0)
    nodes       = $allNodes
    edges       = $allEdges
    notes       = @()
}

foreach ($categoryId in $categoryIds) {
    $padding = 90.0
    $nodes = @()
    foreach ($position in $positions[$categoryId]) {
        $nodes += [ordered]@{
            key  = $position.key
            cat  = $categoryId
            x    = [double]$position.x
            y    = [double]$position.y
            root = [bool]$position.root
            cost = [int]$skills[$position.key].cost
        }
    }

    # Mechanic callouts. They are placed in the empty space around the tree and the
    # canvas grows to include them.
    $notes = @()
    $choiceNodes = @($nodes | Where-Object { $skills[$_.key].required -gt 0 })
    if ($categoryId -eq 'dragon') {
        $classGates = @($nodes | Where-Object {
                $skills[$_.key].rewards | Where-Object {
                    $_.kind -eq 'command' -and $_.unlockCategory -in @('melee', 'ranger', 'summoner', 'arcanist')
                }
            })
        $trainingGates = @($nodes | Where-Object {
                $skills[$_.key].rewards | Where-Object {
                    $_.kind -eq 'command' -and $_.lockCommand -match 'sighmonk_pending_training_'
                }
            })
        if ($classGates.Count -gt 0) {
            $rootNode = $nodes | Where-Object { $_.root } | Select-Object -First 1
            $topY = ($classGates | ForEach-Object { $_.y } | Measure-Object -Minimum).Minimum
            $notes += [ordered]@{
                x     = [double]$rootNode.x
                y     = [double]($topY - 180)
                tone  = 'amber'
                title = 'Pick one class'
                text  = 'Your first Dragon point opens one class. Every dragon kill pays another point, so the other classes open later - nothing is lost by choosing.'
            }
        }
        if ($trainingGates.Count -gt 0) {
            $notes += [ordered]@{
                x     = [double](($trainingGates | ForEach-Object { $_.x } | Measure-Object -Maximum).Maximum + 260)
                y     = [double](($trainingGates | ForEach-Object { $_.y } | Measure-Object -Average).Average)
                tone  = 'violet'
                title = 'Training gates'
                text  = 'A training gate opens the second subclass of a class you already finished. It does not open a new class.'
            }
        }
    } elseif ($choiceNodes.Count -eq 2) {
        $notes += [ordered]@{
            x     = [double](($choiceNodes | ForEach-Object { $_.x } | Measure-Object -Average).Average + 400)
            y     = 0
            tone  = 'amber'
            title = 'One subclass, for now'
            text  = 'Picking a subclass spends the last point of this tree and locks the other choice. Buy this class''s training gate in Draconic Legacy to open it later.'
        }
    } elseif ($categoryId -eq 'base') {
        $root = $nodes | Where-Object { $_.root } | Select-Object -First 1
        $notes += [ordered]@{
            x     = [double]$root.x
            y     = [double]($root.y - 220)
            tone  = 'blue'
            title = 'Adventurer points'
            text  = 'Quest tokens pay for these stats. The capstone costs 1 point, needs 5 spent, and hands over your first Dragon point.'
        }
    }

    $minX = [double]::PositiveInfinity
    $maxX = [double]::NegativeInfinity
    $minY = [double]::PositiveInfinity
    $maxY = [double]::NegativeInfinity
    foreach ($node in $nodes) {
        if ($node.x - $nodeHalfWidth -lt $minX) { $minX = $node.x - $nodeHalfWidth }
        if ($node.x + $nodeHalfWidth -gt $maxX) { $maxX = $node.x + $nodeHalfWidth }
        if ($node.y - $nodeHalfHeight -lt $minY) { $minY = $node.y - $nodeHalfHeight }
        if ($node.y + $nodeHalfHeight -gt $maxY) { $maxY = $node.y + $nodeHalfHeight }
    }
    foreach ($note in $notes) {
        if ($note.x - $noteHalfWidth -lt $minX) { $minX = $note.x - $noteHalfWidth }
        if ($note.x + $noteHalfWidth -gt $maxX) { $maxX = $note.x + $noteHalfWidth }
        if ($note.y - $noteHalfHeight -lt $minY) { $minY = $note.y - $noteHalfHeight }
        if ($note.y + $noteHalfHeight -gt $maxY) { $maxY = $note.y + $noteHalfHeight }
    }

    $shiftX = -$minX + $padding
    $shiftY = -$minY + $padding
    foreach ($node in $nodes) {
        $node.x = [int][math]::Round($node.x + $shiftX, 0)
        $node.y = [int][math]::Round($node.y + $shiftY, 0)
    }
    foreach ($note in $notes) {
        $note.x = [int][math]::Round($note.x + $shiftX, 0)
        $note.y = [int][math]::Round($note.y + $shiftY, 0)
    }

    $edges = @()
    foreach ($edge in $localEdges[$categoryId]) { $edges += $edge }
    $views += [ordered]@{
        id          = $categoryId
        title       = $categories[$categoryId].title
        description = $categories[$categoryId].description
        width       = [int][math]::Round(($maxX - $minX) + 2 * $padding, 0)
        height      = [int][math]::Round(($maxY - $minY) + 2 * $padding, 0)
        nodes       = $nodes
        edges       = $edges
        notes       = $notes
    }
}

$categoryList = @()
foreach ($categoryId in $categoryIds) {
    $categoryList += $categories[$categoryId]
}

$data = [ordered]@{
    categories = $categoryList
    skills     = $skills
    views      = $views
}

$dataJson = ($data | ConvertTo-Json -Depth 12 -Compress).Replace('</', '<\/')
# Windows PowerShell 5.1 escapes the apostrophe as \u0027 and PowerShell 7 does not.
# Normalise it so the generated file is byte-identical on a dev box and in CI.
$dataJson = $dataJson.Replace('\u0027', "'")

if ($hints.Count -gt 0) {
    foreach ($hint in $hints) {
        Write-Output "hint $hint"
    }
}

$template = @'
<!DOCTYPE html>
<!-- Generated by scripts/generate-skill-trees.ps1 from config/puffish_skills. Do not edit by hand. -->
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Foursworn skill trees</title>
<style>
  :root { color-scheme: dark; }
  * { box-sizing: border-box; }
  html, body { margin: 0; }
  body { background: #0f172a; color: #e2e8f0; font-family: "Segoe UI", Arial, sans-serif; }
  header { padding: 22px 24px 0; }
  h1 { margin: 0 0 6px; font-size: 26px; }
  header p { margin: 0 0 12px; max-width: 88ch; color: #cbd5e1; line-height: 1.55; font-size: 14px; }
  header p code { color: #e2e8f0; }
  .tabs { display: flex; flex-wrap: wrap; gap: 6px; margin: 14px 0 6px; }
  .tabs button { font: inherit; font-size: 13px; color: #e2e8f0; background: #1e293b; border: 1px solid #334155; border-radius: 999px; padding: 6px 14px; cursor: pointer; }
  .tabs button:hover { border-color: #60a5fa; }
  .tabs button[aria-selected="true"] { background: #1d4ed8; border-color: #60a5fa; color: #fff; }
  .tabs button .dot { display: inline-block; width: 8px; height: 8px; margin-right: 7px; border-radius: 50%; vertical-align: 1px; }
  .legend { list-style: none; display: flex; flex-wrap: wrap; gap: 6px 20px; margin: 0; padding: 8px 24px 0; font-size: 12px; color: #cbd5e1; }
  .legend li { display: flex; align-items: center; gap: 7px; }
  .legend i { display: inline-block; width: 26px; height: 0; border-top: 2px solid #475569; }
  .legend i.exclusive { border-top: 2px dashed #ef4444; }
  .legend i.gate { border-top: 2px dashed #f59e0b; }
  .legend i.root { width: 13px; height: 13px; border: 2px solid #e2e8f0; border-radius: 4px; }
  main { padding: 10px 0 40px; }
  .view[hidden] { display: none; }
  .view-head { padding: 8px 24px 0; max-width: 1000px; }
  .view-head h2 { margin: 0 0 4px; font-size: 19px; display: flex; align-items: center; gap: 10px; }
  .view-head h2 .dot { width: 12px; height: 12px; border-radius: 50%; display: inline-block; }
  .view-head p { margin: 0 0 6px; color: #cbd5e1; line-height: 1.5; font-size: 14px; max-width: 86ch; }
  .view-head .facts { color: #94a3b8; font-size: 12.5px; }
  .toolbar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 10px 24px 8px; }
  .toolbar button { font: inherit; font-size: 13px; color: #e2e8f0; background: #1e293b; border: 1px solid #334155; border-radius: 7px; padding: 5px 12px; cursor: pointer; min-width: 38px; }
  .toolbar button:hover { border-color: #60a5fa; }
  .toolbar .zoom-label { color: #94a3b8; font-size: 12.5px; min-width: 44px; }
  .toolbar .tip { color: #64748b; font-size: 12px; }
  .viewport { overflow: auto; margin: 0 24px; border: 1px solid #1e293b; border-radius: 10px; background: #0b1220; background-image: radial-gradient(#16233a 1px, transparent 1px); background-size: 24px 24px; max-height: calc(100vh - 220px); cursor: grab; }
  .viewport.panning { cursor: grabbing; user-select: none; }
  .canvas { position: relative; transform-origin: 0 0; }
  .edges { position: absolute; inset: 0; pointer-events: none; }
  .edge { stroke: #475569; stroke-width: 2; }
  .edge.exclusive { stroke: #ef4444; stroke-dasharray: 7 6; opacity: .8; }
  .edge.gate { stroke: #f59e0b; stroke-dasharray: 3 7; stroke-width: 2.4; opacity: .85; }
  .edge.is-active { stroke: #e2e8f0; opacity: 1; stroke-width: 3; }
  .node { position: absolute; width: 168px; height: 76px; margin: -38px 0 0 -84px; display: flex; flex-direction: column; justify-content: center; gap: 2px; padding: 8px 10px 16px; background: #111c2e; border: 2px solid var(--c, #475569); border-radius: 11px; color: var(--c, #e2e8f0); cursor: pointer; box-shadow: 0 2px 10px rgba(0, 0, 0, .35); text-align: left; transition: transform .08s ease, box-shadow .08s ease, opacity .12s ease, border-color .12s ease; }
  .node:hover, .node:focus-visible { transform: scale(1.05); z-index: 3; box-shadow: 0 0 0 3px rgba(226, 232, 240, .25); outline: none; }
  .node.root { border-width: 3px; box-shadow: 0 0 0 4px rgba(226, 232, 240, .14), 0 2px 10px rgba(0, 0, 0, .35); }
  .node .node-title { font-size: 12.5px; font-weight: 650; line-height: 1.15; color: #f8fafc; overflow: hidden; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; }
  .node .node-desc { font-size: 10.5px; line-height: 1.2; color: #94a3b8; overflow: hidden; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; }
  .node .cost { position: absolute; right: 9px; bottom: 5px; font-size: 12px; font-weight: 800; font-style: italic; color: var(--cost-color, #5eead4); letter-spacing: .2px; }
  .node .req { position: absolute; left: 9px; bottom: 5px; font-size: 10.5px; font-weight: 600; font-style: italic; color: #c4b5fd; }
  .node .gate-mark { position: absolute; top: -9px; right: -9px; width: 20px; height: 20px; border-radius: 50%; background: #f59e0b; color: #0f172a; font-size: 12px; font-weight: 700; line-height: 20px; text-align: center; }
  .note { position: absolute; width: 320px; padding: 11px 13px 12px; border-radius: 11px; border: 1px solid; transform: translate(-50%, -50%); font-size: 12px; line-height: 1.4; pointer-events: none; box-shadow: 0 8px 22px rgba(0, 0, 0, .4); z-index: 2; }
  .note h4 { margin: 0 0 4px; font-size: 12.5px; letter-spacing: .2px; }
  .note.amber { background: rgba(120, 53, 15, .55); border-color: #f59e0b; color: #fde68a; }
  .note.amber h4 { color: #fbbf24; }
  .note.violet { background: rgba(76, 29, 149, .5); border-color: #a78bfa; color: #ddd6fe; }
  .note.violet h4 { color: #c4b5fd; }
  .note.blue { background: rgba(12, 74, 110, .55); border-color: #38bdf8; color: #bae6fd; }
  .note.blue h4 { color: #7dd3fc; }
  .canvas.hovering .node:not(.is-active):not(.is-neighbour) { opacity: .3; }
  .canvas.hovering .edge:not(.is-active) { opacity: .12; }
  #tooltip { position: fixed; z-index: 20; max-width: 340px; padding: 12px 14px; background: #111827; border: 1px solid #334155; border-radius: 9px; box-shadow: 0 12px 32px rgba(0, 0, 0, .55); font-size: 13px; line-height: 1.45; pointer-events: none; }
  #tooltip[hidden] { display: none; }
  #tooltip h3 { margin: 0 0 2px; font-size: 15px; }
  #tooltip .tt-cat { margin: 0 0 8px; color: #94a3b8; font-size: 12px; }
  #tooltip .tt-badge { display: inline-block; margin: 0 6px 6px 0; padding: 2px 8px; border-radius: 999px; font-size: 11.5px; font-style: italic; font-weight: 700; }
  #tooltip .tt-badge.cost { background: rgba(94, 234, 212, .14); border: 1px solid #5eead4; color: #5eead4; }
  #tooltip .tt-badge.req { background: rgba(196, 181, 253, .14); border: 1px solid #c4b5fd; color: #c4b5fd; }
  #tooltip p { margin: 0 0 8px; color: #e2e8f0; }
  #tooltip ul { margin: 0 0 8px; padding-left: 18px; }
  #tooltip li { margin: 2px 0; }
  #tooltip li .attr-id { display: block; color: #64748b; font-size: 10.5px; font-family: Consolas, monospace; }
  #tooltip .tt-excl { margin: 6px 0 0; color: #fca5a5; font-size: 12px; }
  #tooltip .tt-id { display: block; margin-top: 8px; padding-top: 7px; border-top: 1px solid #1e293b; color: #64748b; font-family: Consolas, monospace; font-size: 11px; }
  footer { padding: 0 24px 28px; color: #64748b; font-size: 12px; }
  footer code { color: #94a3b8; }
</style>
</head>
<body>
<header>
<h1>Foursworn skill trees</h1>
<p>Generated from <code>config/puffish_skills</code> by <code>scripts/generate-skill-trees.ps1</code>. Every node shows its title, what it gives and its point cost; hover or focus one for the full reward list. The <b>All trees</b> tab puts the Adventurer tree at the root, the classes below the dragon gates and each subclass under its class; dashed amber lines are gate skills that open another tree, and a &#8599; badge marks a gate node. Solid lines are normal connections, dashed red lines are exclusive pairs. Coloured notes explain the class and subclass rules.</p>
<nav class="tabs" id="tabs" role="tablist" aria-label="Skill tree views"></nav>
<ul class="legend">
  <li><i></i>normal connection</li>
  <li><i class="exclusive"></i>exclusive pair</li>
  <li><i class="gate"></i>opens another tree</li>
  <li><i class="root"></i>root node</li>
  <li>&#8599; gate node</li>
  <li><i style="border-top:none;color:#5eead4;font-style:italic;font-weight:700">1</i>point cost</li>
  <li style="color:#c4b5fd;font-style:italic">requires N spent points</li>
</ul>
</header>
<main id="views"></main>
<noscript><p style="padding:0 24px;color:#fca5a5">This page renders the trees with JavaScript. The source data is in <code>config/puffish_skills</code> and <a href="__REPO__/blob/main/docs/progression.md" style="color:#93c5fd">progression.md</a> describes the format.</p></noscript>
<div id="tooltip" role="tooltip" hidden></div>
<footer>Data source: <code>config/puffish_skills/categories/&lt;id&gt;/{category,skills,definitions,connections}.json</code>. Generated file, do not edit by hand; open <a href="__REPO__" style="color:#93c5fd">__REPO__</a> for the JSON, the generator and the rest of the pack.</footer>
<script>
const TREE_DATA = __DATA__;

(function () {
  const data = TREE_DATA;
  const catById = {};
  data.categories.forEach(function (category) { catById[category.id] = category; });

  const tooltip = document.getElementById('tooltip');
  const tabs = document.getElementById('tabs');
  const viewsHost = document.getElementById('views');
  const viewState = {};
  const views = {};

  function el(tag, className, text) {
    const node = document.createElement(tag);
    if (className) { node.className = className; }
    if (text !== undefined && text !== null && text !== '') { node.textContent = text; }
    return node;
  }

  function humanize(id) {
    let leaf = String(id || '').split(':').pop();
    if (leaf.indexOf('generic.') === 0) { leaf = leaf.slice(8); }
    return leaf.replace(/_/g, ' ').replace(/\b\w/g, function (letter) { return letter.toUpperCase(); });
  }

  function formatNumber(value) {
    const number = Number(value);
    if (!isFinite(number)) { return String(value); }
    if (Number.isInteger(number)) { return String(number); }
    return String(Math.round(number * 10000) / 10000);
  }

  function glyph(item) {
    const leaf = String(item || '').split(':').pop();
    const words = leaf.split(/[_\s-]+/).filter(Boolean);
    if (words.length === 0) { return '?'; }
    if (words.length === 1) { return words[0].slice(0, 2).toUpperCase(); }
    return (words[0].charAt(0) + words[1].charAt(0)).toUpperCase();
  }

  function costColor(cost) {
    if (cost >= 3) { return '#f87171'; }
    if (cost === 2) { return '#fbbf24'; }
    return '#5eead4';
  }

  function operationLabel(operation) {
    if (operation === 'multiply_base') { return 'multiplier on base'; }
    if (operation === 'multiply_total') { return 'multiplier on total'; }
    return 'flat';
  }

  function breadcrumb(category) {
    const parts = [];
    let current = category;
    while (current) {
      parts.unshift(current.title);
      current = current.parent ? catById[current.parent] : null;
    }
    return parts.join(' \u203a ');
  }

  function buildTooltip(key) {
    const skill = data.skills[key];
    if (!skill) { return null; }
    const category = catById[key.split('/')[0]];
    const fragment = document.createDocumentFragment();
    fragment.appendChild(el('h3', null, skill.title));

    fragment.appendChild(el('div', 'tt-cat', category ? breadcrumb(category) : ''));
    const badges = el('div');
    badges.appendChild(el('span', 'tt-badge cost', skill.cost > 0 ? 'cost ' + skill.cost : 'free'));
    if (skill.required > 0) {
      badges.appendChild(el('span', 'tt-badge req', 'requires ' + skill.required + ' spent points'));
    }
    fragment.appendChild(badges);

    if (skill.description) {
      fragment.appendChild(el('p', null, skill.description));
    }

    if (skill.rewards && skill.rewards.length > 0) {
      const list = el('ul');
      skill.rewards.forEach(function (reward) {
        if (reward.kind === 'attribute') {
          const item = el('li');
          const sign = Number(reward.value) >= 0 ? '+' : '';
          const name = humanize(reward.attribute);
          item.appendChild(el('b', null, sign + formatNumber(reward.value) + ' ' + name));
          item.appendChild(document.createTextNode(' (' + operationLabel(reward.operation) + ')'));
          item.appendChild(el('span', 'attr-id', reward.attribute));
          list.appendChild(item);
        } else if (reward.kind === 'command') {
          if (reward.unlockCategory && catById[reward.unlockCategory]) {
            const target = catById[reward.unlockCategory];
            list.appendChild(el('li', null, 'Unlocks the ' + target.title + ' tree (' + reward.unlockPoints + ' points)'));
          }
          if (reward.flag) {
            const item = el('li');
            item.appendChild(document.createTextNode('Sets quest flag '));
            item.appendChild(el('code', null, reward.flag));
            list.appendChild(item);
          }
          if (!reward.unlockCategory && !reward.flag && reward.raw) {
            list.appendChild(el('li', null, reward.raw));
          }
        } else if (reward.type) {
          list.appendChild(el('li', null, 'Reward: ' + reward.type));
        }
      });
      if (list.childNodes.length > 0) { fragment.appendChild(list); }
    }

    if (skill.exclusive && skill.exclusive.length > 0) {
      const names = skill.exclusive.map(function (otherKey) {
        const other = data.skills[otherKey];
        return other ? other.title : otherKey;
      });
      fragment.appendChild(el('div', 'tt-excl', 'Exclusive with: ' + names.join(', ')));
    }

    fragment.appendChild(el('div', 'tt-id', key));
    return fragment;
  }

  function placeTooltip(node) {
    tooltip.hidden = false;
    const rect = node.getBoundingClientRect();
    const width = tooltip.offsetWidth;
    const height = tooltip.offsetHeight;
    let left = rect.right + 14;
    if (left + width > window.innerWidth - 12) {
      left = rect.left - width - 14;
    }
    if (left < 12) { left = 12; }
    let top = rect.top + rect.height / 2 - height / 2;
    if (top + height > window.innerHeight - 12) { top = window.innerHeight - height - 12; }
    if (top < 12) { top = 12; }
    tooltip.style.left = left + 'px';
    tooltip.style.top = top + 'px';
  }

  function hideTooltip() {
    tooltip.hidden = true;
  }

  function neighbours(viewId, key) {
    const result = { nodes: {}, edges: {} };
    const view = views[viewId];
    view.edgeElements.forEach(function (entry) {
      if (entry.edge.from === key || entry.edge.to === key) {
        const other = entry.edge.from === key ? entry.edge.to : entry.edge.from;
        result.nodes[other] = true;
        result.edges[entry.index] = true;
      }
    });
    return result;
  }

  function clearHighlight(view) {
    view.canvas.classList.remove('hovering');
    view.canvas.querySelectorAll('.node.is-active, .node.is-neighbour').forEach(function (node) {
      node.classList.remove('is-active', 'is-neighbour');
    });
    view.canvas.querySelectorAll('.edge.is-active').forEach(function (edge) {
      edge.classList.remove('is-active');
    });
  }

  function highlight(viewId, key) {
    const view = views[viewId];
    clearHighlight(view);
    const related = neighbours(viewId, key);
    view.canvas.classList.add('hovering');
    const active = view.nodeElements[key];
    if (active) { active.classList.add('is-active'); }
    Object.keys(related.nodes).forEach(function (otherKey) {
      const node = view.nodeElements[otherKey];
      if (node) { node.classList.add('is-neighbour'); }
    });
    view.edgeElements.forEach(function (entry) {
      if (related.edges[entry.index]) { entry.element.classList.add('is-active'); }
    });
  }

  function applyZoom(view, value) {
    const zoom = Math.min(2, Math.max(0.1, value));
    viewState[view.id].zoom = zoom;
    view.canvas.style.zoom = zoom;
    view.zoomLabel.textContent = Math.round(zoom * 100) + '%';
  }

  function fitZoom(view) {
    const availableWidth = view.viewport.clientWidth - 8;
    const availableHeight = Math.max(240, window.innerHeight - 240);
    const zoom = Math.min(availableWidth / view.width, availableHeight / view.height, 1);
    applyZoom(view, zoom);
    view.viewport.scrollLeft = 0;
    view.viewport.scrollTop = 0;
  }

  function renderView(view) {
    const section = el('section', 'view');
    section.id = 'view-' + view.id;
    section.dataset.view = view.id;

    const head = el('div', 'view-head');
    const heading = el('h2');
    const category = view.id === 'all' ? null : catById[view.id];
    if (category) {
      const dot = el('span', 'dot');
      dot.style.background = category.color;
      heading.appendChild(dot);
    }
    heading.appendChild(document.createTextNode(category ? breadcrumb(category) : view.title));
    head.appendChild(heading);
    if (view.description) { head.appendChild(el('p', null, view.description)); }
    if (category) {
      head.appendChild(el('div', 'facts', 'Starting points: ' + category.startingPoints + ' \u00b7 Spend limit: ' + category.spentLimit + ' \u00b7 ' + view.nodes.length + ' skills'));
    } else {
      const total = data.views.slice(1).reduce(function (sum, entry) { return sum + entry.nodes.length; }, 0);
      head.appendChild(el('div', 'facts', data.views.length - 1 + ' trees \u00b7 ' + total + ' skills'));
    }
    section.appendChild(head);

    const toolbar = el('div', 'toolbar');
    const out = el('button', null, '-');
    out.type = 'button';
    out.title = 'Zoom out';
    const fit = el('button', null, 'Fit');
    fit.type = 'button';
    fit.title = 'Fit the tree to the window';
    const zoomIn = el('button', null, '+');
    zoomIn.type = 'button';
    zoomIn.title = 'Zoom in';
    const label = el('span', 'zoom-label', '100%');
    const hint = el('span', 'tip', 'drag the background to pan');
    toolbar.appendChild(out);
    toolbar.appendChild(fit);
    toolbar.appendChild(zoomIn);
    toolbar.appendChild(label);
    toolbar.appendChild(hint);
    section.appendChild(toolbar);

    const viewport = el('div', 'viewport');
    const canvas = el('div', 'canvas');
    canvas.style.width = view.width + 'px';
    canvas.style.height = view.height + 'px';

    const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
    svg.setAttribute('class', 'edges');
    svg.setAttribute('width', String(view.width));
    svg.setAttribute('height', String(view.height));
    canvas.appendChild(svg);

    const nodeElements = {};
    const edgeElements = [];
    const nodeByKey = {};
    view.nodes.forEach(function (node) { nodeByKey[node.key] = node; });

    view.edges.forEach(function (edge, index) {
      const from = nodeByKey[edge.from];
      const to = nodeByKey[edge.to];
      if (!from || !to) { return; }
      const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
      line.setAttribute('x1', String(from.x));
      line.setAttribute('y1', String(from.y));
      line.setAttribute('x2', String(to.x));
      line.setAttribute('y2', String(to.y));
      line.setAttribute('class', 'edge ' + edge.type);
      svg.appendChild(line);
      edgeElements.push({ index: index, edge: edge, element: line });
    });

    view.nodes.forEach(function (node) {
      const skill = data.skills[node.key];
      const categoryInfo = catById[node.cat];
      const element = el('div', 'node' + (node.root ? ' root' : ''));
      element.tabIndex = 0;
      element.dataset.key = node.key;
      element.setAttribute('role', 'button');
      element.setAttribute('aria-label', (skill ? skill.title : node.key) + ' \u2014 ' + (categoryInfo ? categoryInfo.title : node.cat));
      element.style.left = node.x + 'px';
      element.style.top = node.y + 'px';
      element.style.setProperty('--c', categoryInfo ? categoryInfo.color : '#475569');
      element.style.setProperty('--cost-color', costColor(node.cost));
      element.appendChild(el('span', 'node-title', skill && skill.title ? skill.title : node.key));
      if (skill && skill.description) {
        element.appendChild(el('span', 'node-desc', skill.description));
      }
      if (node.cost > 0) { element.appendChild(el('span', 'cost', String(node.cost))); }
      if (skill && skill.required > 0) { element.appendChild(el('span', 'req', 'requires ' + skill.required)); }
      const unlocks = skill && skill.rewards && skill.rewards.some(function (reward) { return reward.unlockCategory; });
      if (unlocks) { element.appendChild(el('span', 'gate-mark', '\u2197')); }
      canvas.appendChild(element);
      nodeElements[node.key] = element;
    });

    (view.notes || []).forEach(function (note) {
      const element = el('div', 'note ' + note.tone);
      element.style.left = note.x + 'px';
      element.style.top = note.y + 'px';
      element.appendChild(el('h4', null, note.title));
      element.appendChild(el('div', null, note.text));
      canvas.appendChild(element);
    });

    section.appendChild(viewport);
    viewport.appendChild(canvas);
    viewsHost.appendChild(section);

    const viewRecord = {
      id: view.id,
      width: view.width,
      height: view.height,
      section: section,
      viewport: viewport,
      canvas: canvas,
      zoomLabel: label,
      nodeElements: nodeElements,
      edgeElements: edgeElements
    };
    views[view.id] = viewRecord;
    viewState[view.id] = { zoom: 1 };

    out.addEventListener('click', function () { applyZoom(viewRecord, viewState[view.id].zoom / 1.25); });
    zoomIn.addEventListener('click', function () { applyZoom(viewRecord, viewState[view.id].zoom * 1.25); });
    fit.addEventListener('click', function () { fitZoom(viewRecord); });

    canvas.addEventListener('mouseover', function (event) {
      const node = event.target.closest && event.target.closest('.node');
      if (node) { showNode(node); }
    });
    canvas.addEventListener('mouseout', function (event) {
      const node = event.target.closest && event.target.closest('.node');
      if (!node) { return; }
      if (event.relatedTarget && node.contains(event.relatedTarget)) { return; }
      hideTooltip();
      clearHighlight(viewRecord);
    });
    canvas.addEventListener('focusin', function (event) {
      if (event.target.classList && event.target.classList.contains('node')) { showNode(event.target); }
    });
    canvas.addEventListener('focusout', function (event) {
      if (!event.target.classList || !event.target.classList.contains('node')) { return; }
      hideTooltip();
      clearHighlight(viewRecord);
    });

    function showNode(node) {
      const key = node.dataset.key;
      const content = buildTooltip(key);
      if (!content) { return; }
      tooltip.replaceChildren(content);
      placeTooltip(node);
      highlight(viewRecord.id, key);
    }

    let panning = false;
    let startX = 0;
    let startY = 0;
    let startLeft = 0;
    let startTop = 0;
    viewport.addEventListener('pointerdown', function (event) {
      if (event.button !== 0) { return; }
      if (event.target.closest && event.target.closest('.node')) { return; }
      panning = true;
      startX = event.clientX;
      startY = event.clientY;
      startLeft = viewport.scrollLeft;
      startTop = viewport.scrollTop;
      viewport.classList.add('panning');
      viewport.setPointerCapture(event.pointerId);
    });
    viewport.addEventListener('pointermove', function (event) {
      if (!panning) { return; }
      viewport.scrollLeft = startLeft - (event.clientX - startX);
      viewport.scrollTop = startTop - (event.clientY - startY);
      hideTooltip();
    });
    function endPan() {
      panning = false;
      viewport.classList.remove('panning');
    }
    viewport.addEventListener('pointerup', endPan);
    viewport.addEventListener('pointercancel', endPan);
    viewport.addEventListener('scroll', hideTooltip, { passive: true });

    return section;
  }

  data.views.forEach(function (view) { renderView(view); });

  data.views.forEach(function (view) {
    const button = el('button', null, view.title);
    button.type = 'button';
    button.setAttribute('role', 'tab');
    button.dataset.view = view.id;
    button.setAttribute('aria-selected', 'false');
    if (view.id !== 'all') {
      const category = catById[view.id];
      const dot = el('span', 'dot');
      dot.style.background = category.color;
      button.prepend(dot);
    }
    tabs.appendChild(button);
    button.addEventListener('click', function () { activate(view.id, true); });
  });

  function activate(viewId, updateHash) {
    if (!views[viewId]) { viewId = 'all'; }
    Object.keys(views).forEach(function (id) {
      views[id].section.hidden = id !== viewId;
    });
    Array.prototype.forEach.call(tabs.children, function (button) {
      button.setAttribute('aria-selected', button.dataset.view === viewId ? 'true' : 'false');
    });
    hideTooltip();
    if (updateHash) {
      try {
        history.replaceState(null, '', '#' + viewId);
      } catch (error) {
        location.hash = viewId;
      }
    }
  }

  window.addEventListener('hashchange', function () {
    activate(location.hash.slice(1) || 'all', false);
  });

  activate(location.hash.slice(1) || 'all', false);
})();
</script>
</body>
</html>
'@

$htmlText = $template.Replace('__DATA__', $dataJson).Replace('__REPO__', $repoUrl)
$htmlText = $htmlText.Replace("`r`n", "`n")
if (-not $htmlText.EndsWith("`n")) {
    $htmlText += "`n"
}

$name = 'docs/skills.html'
if (Test-Path -LiteralPath $htmlPath) {
    $current = [System.IO.File]::ReadAllText($htmlPath)
    if ($current -ceq $htmlText) {
        if (-not $Check) { Write-Output "unchanged $name" }
        return
    }
}

if ($Check) {
    throw "skill trees are out of date: $name (run scripts/generate-skill-trees.ps1)"
}

[System.IO.File]::WriteAllText($htmlPath, $htmlText, [System.Text.UTF8Encoding]::new($false))
Write-Output "updated $name ($($skills.Count) skills, $($allEdges.Count) edges, $($views.Count) views)"



