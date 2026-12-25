[CmdletBinding()]
param(
    [switch]$Check
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$keybindingsPath = Join-Path $root 'config\defaultoptions\keybindings.txt'
$mappingPath = Join-Path $root 'scripts\keybind-map.json'
$docsPath = Join-Path $root 'docs\keybinds.md'
$svgPath = Join-Path $root 'docs\keybinds.svg'
$htmlPath = Join-Path $root 'docs\keybinds.html'

# GitHub serves a committed .html file as source, so the rendered page is linked through
# raw.githack, which serves the same file from this repository with the HTML content type.
$pageUrl = 'https://raw.githack.com/sighmonk/foursworn/main/docs/keybinds.html'

foreach ($required in @($keybindingsPath, $mappingPath)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "missing $required"
    }
}

function ConvertTo-HtmlText([string]$text) {
    return $text.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
}

function Format-CodeSpan([string]$text) {
    if ($text.Contains('`')) {
        return '`` ' + $text + ' ``'
    }
    return '`' + $text + '`'
}

function Format-TableCell([string]$text) {
    return $text.Replace('|', '\|')
}

function Get-FallbackLabel([string]$action) {
    $leaf = ($action -split '\.')[-1]
    $leaf = ($leaf -replace '[_-]+', ' ').Trim()
    if (-not $leaf) {
        return $action
    }
    return $leaf.Substring(0, 1).ToUpperInvariant() + $leaf.Substring(1)
}

function Get-NamespaceName([string]$action) {
    $segments = $action -split '\.'
    $namespace = $segments[0]
    if ($segments.Count -gt 1 -and @('key', 'gui', 'keybinds') -contains $namespace) {
        $namespace = $segments[1]
    }
    return (Get-FallbackLabel $namespace)
}

$mapping = Get-Content -LiteralPath $mappingPath -Raw | ConvertFrom-Json

$groups = @{}
$groupOrder = @{}
$groupIndex = 0
foreach ($group in @($mapping.groups)) {
    $groups[[string]$group.id] = $group
    $groupOrder[[string]$group.id] = $groupIndex
    $groupIndex++
}
if (-not $groups.ContainsKey('other')) {
    throw 'scripts/keybind-map.json must define the "other" group'
}

$actions = @{}
foreach ($property in @($mapping.actions.PSObject.Properties)) {
    $actions[$property.Name] = $property.Value
}

$vanilla = @{}
foreach ($property in @($mapping.vanilla.PSObject.Properties)) {
    $vanilla[$property.Name] = $property.Value
}

$excluded = @{}
if ($mapping.PSObject.Properties.Name -contains 'exclude') {
    foreach ($action in @($mapping.exclude)) {
        if ($action) {
            $excluded[[string]$action] = $true
        }
    }
}

$modNames = @{}
function Resolve-ModName([string]$slug) {
    if (-not $slug) {
        return ''
    }
    if ($modNames.ContainsKey($slug)) {
        return $modNames[$slug]
    }
    $path = Join-Path $root ('mods\' + $slug + '.pw.toml')
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Warning "scripts/keybind-map.json points at missing mods/$slug.pw.toml"
        $modNames[$slug] = $slug
        return $slug
    }
    foreach ($line in [System.IO.File]::ReadAllLines($path)) {
        if ($line -match '^name\s*=\s*"(?<name>[^"]+)"') {
            $modNames[$slug] = $Matches['name']
            return $Matches['name']
        }
    }
    $modNames[$slug] = $slug
    return $slug
}

$keyNames = @{
    'key.keyboard.escape' = 'Esc'
    'key.keyboard.grave.accent' = '`'
    'key.keyboard.minus' = '-'
    'key.keyboard.equal' = '='
    'key.keyboard.backspace' = 'Backspace'
    'key.keyboard.tab' = 'Tab'
    'key.keyboard.left.bracket' = '['
    'key.keyboard.right.bracket' = ']'
    'key.keyboard.backslash' = '\'
    'key.keyboard.caps.lock' = 'Caps Lock'
    'key.keyboard.semicolon' = ';'
    'key.keyboard.apostrophe' = "'"
    'key.keyboard.enter' = 'Enter'
    'key.keyboard.left.shift' = 'Left Shift'
    'key.keyboard.right.shift' = 'Right Shift'
    'key.keyboard.left.control' = 'Left Ctrl'
    'key.keyboard.right.control' = 'Right Ctrl'
    'key.keyboard.left.alt' = 'Left Alt'
    'key.keyboard.right.alt' = 'Right Alt'
    'key.keyboard.left.win' = 'Left Win'
    'key.keyboard.right.win' = 'Right Win'
    'key.keyboard.menu' = 'Menu'
    'key.keyboard.space' = 'Space'
    'key.keyboard.comma' = ','
    'key.keyboard.period' = '.'
    'key.keyboard.slash' = '/'
    'key.keyboard.num.lock' = 'Num Lock'
    'key.keyboard.keypad.divide' = 'Numpad /'
    'key.keyboard.keypad.multiply' = 'Numpad *'
    'key.keyboard.keypad.subtract' = 'Numpad -'
    'key.keyboard.keypad.add' = 'Numpad +'
    'key.keyboard.keypad.enter' = 'Numpad Enter'
    'key.keyboard.keypad.decimal' = 'Numpad .'
    'key.mouse.left' = 'Mouse Left'
    'key.mouse.middle' = 'Mouse Middle'
    'key.mouse.right' = 'Mouse Right'
    'key.mouse.4' = 'Mouse 4'
    'key.mouse.5' = 'Mouse 5'
}
for ($digit = 0; $digit -le 9; $digit++) {
    $keyNames["key.keyboard.$digit"] = [string]$digit
    $keyNames["key.keyboard.keypad.$digit"] = "Numpad $digit"
}
foreach ($letter in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.ToCharArray()) {
    $keyNames["key.keyboard.$($letter.ToString().ToLowerInvariant())"] = $letter.ToString()
}
for ($functionKey = 1; $functionKey -le 12; $functionKey++) {
    $keyNames["key.keyboard.f$functionKey"] = "F$functionKey"
}

$capIds = @{
    'key.keyboard.escape' = 'Esc'
    'key.keyboard.grave.accent' = 'Backtick'
    'key.keyboard.minus' = 'Minus'
    'key.keyboard.equal' = 'Equal'
    'key.keyboard.backspace' = 'Backspace'
    'key.keyboard.tab' = 'Tab'
    'key.keyboard.left.bracket' = 'LBracket'
    'key.keyboard.right.bracket' = 'RBracket'
    'key.keyboard.backslash' = 'Backslash'
    'key.keyboard.caps.lock' = 'CapsLock'
    'key.keyboard.semicolon' = 'Semicolon'
    'key.keyboard.apostrophe' = 'Apostrophe'
    'key.keyboard.enter' = 'Enter'
    'key.keyboard.left.shift' = 'LShift'
    'key.keyboard.right.shift' = 'RShift'
    'key.keyboard.left.control' = 'LCtrl'
    'key.keyboard.right.control' = 'RCtrl'
    'key.keyboard.left.alt' = 'LAlt'
    'key.keyboard.right.alt' = 'RAlt'
    'key.keyboard.left.win' = 'LWin'
    'key.keyboard.right.win' = 'RWin'
    'key.keyboard.menu' = 'Menu'
    'key.keyboard.space' = 'Space'
    'key.keyboard.comma' = 'Comma'
    'key.keyboard.period' = 'Period'
    'key.keyboard.slash' = 'Slash'
    'key.keyboard.num.lock' = 'NumLock'
    'key.keyboard.keypad.divide' = 'NumpadDivide'
    'key.keyboard.keypad.multiply' = 'NumpadMultiply'
    'key.keyboard.keypad.subtract' = 'NumpadSubtract'
    'key.keyboard.keypad.add' = 'NumpadAdd'
    'key.keyboard.keypad.enter' = 'NumpadEnter'
    'key.keyboard.keypad.decimal' = 'NumpadDecimal'
    'key.mouse.left' = 'MouseLeft'
    'key.mouse.middle' = 'MouseMiddle'
    'key.mouse.right' = 'MouseRight'
    'key.mouse.4' = 'Mouse4'
    'key.mouse.5' = 'Mouse5'
}
for ($digit = 0; $digit -le 9; $digit++) {
    $capIds["key.keyboard.$digit"] = [string]$digit
    $capIds["key.keyboard.keypad.$digit"] = "Numpad$digit"
}
foreach ($letter in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.ToCharArray()) {
    $capIds["key.keyboard.$($letter.ToString().ToLowerInvariant())"] = $letter.ToString()
}
for ($functionKey = 1; $functionKey -le 12; $functionKey++) {
    $capIds["key.keyboard.f$functionKey"] = "F$functionKey"
}

function Get-BaseName([string]$base) {
    if ($keyNames.ContainsKey($base)) {
        return $keyNames[$base]
    }
    return (($base -split '\.')[-1])
}

function ConvertFrom-KeyValue([string]$value) {
    $parts = $value.Split(':')
    $base = $parts[0].Trim()
    $modifiers = New-Object System.Collections.Generic.List[string]
    for ($index = 1; $index -lt $parts.Length; $index++) {
        $token = $parts[$index].Trim().ToUpperInvariant()
        switch ($token) {
            'CONTROL' { if (-not $modifiers.Contains('Ctrl')) { $modifiers.Add('Ctrl') } }
            'CTRL' { if (-not $modifiers.Contains('Ctrl')) { $modifiers.Add('Ctrl') } }
            'SHIFT' { if (-not $modifiers.Contains('Shift')) { $modifiers.Add('Shift') } }
            'ALT' { if (-not $modifiers.Contains('Alt')) { $modifiers.Add('Alt') } }
            default {
                if ($token -and -not $modifiers.Contains($token)) {
                    $modifiers.Add($token)
                }
            }
        }
    }
    $ordered = New-Object System.Collections.Generic.List[string]
    foreach ($name in @('Ctrl', 'Alt', 'Shift')) {
        if ($modifiers.Contains($name)) {
            $ordered.Add($name)
        }
    }
    foreach ($name in $modifiers) {
        if (-not $ordered.Contains($name)) {
            $ordered.Add($name)
        }
    }
    return [pscustomobject]@{
        Base = $base
        Modifiers = [string[]]$ordered
        IsCombo = ($ordered.Count -gt 0)
    }
}

function Format-Binding($parsed) {
    $name = Get-BaseName $parsed.Base
    if ($parsed.Modifiers.Count -eq 0) {
        return $name
    }
    return (($parsed.Modifiers -join '+') + '+' + $name)
}

function Format-GroupName([string]$id) {
    if ($groups.ContainsKey($id)) {
        return [string]$groups[$id].title
    }
    return [string]$groups['other'].title
}

$rawBindings = New-Object System.Collections.Specialized.OrderedDictionary
foreach ($line in [System.IO.File]::ReadAllLines($keybindingsPath)) {
    if ($line -match '^key_(?<action>[A-Za-z0-9_.\-]+)[:=](?<value>key\..+)$') {
        $rawBindings[$Matches['action']] = $Matches['value'].Trim()
    }
}

$bindings = New-Object System.Collections.Generic.List[object]
$unmapped = New-Object System.Collections.Generic.List[string]

foreach ($action in $rawBindings.Keys) {
    $value = [string]$rawBindings[$action]
    $parsed = ConvertFrom-KeyValue $value
    if ($parsed.Base -eq 'key.keyboard.unknown') {
        continue
    }
    if ($excluded.ContainsKey($action)) {
        continue
    }

    $label = ''
    $groupId = 'other'
    $modSlug = ''

    if ($vanilla.ContainsKey($action)) {
        $entry = $vanilla[$action]
        $showVanilla = $false
        if ($entry.PSObject.Properties.Name -contains 'show') {
            $showVanilla = [bool]$entry.show
        }
        if ($value -eq [string]$entry.default -and -not $showVanilla) {
            continue
        }
        $label = [string]$entry.label
        $groupId = [string]$entry.group
        if ($entry.PSObject.Properties.Name -contains 'mod') {
            $modSlug = [string]$entry.mod
        }
    } elseif ($actions.ContainsKey($action)) {
        $entry = $actions[$action]
        $label = [string]$entry.label
        $groupId = [string]$entry.group
        if ($entry.PSObject.Properties.Name -contains 'mod') {
            $modSlug = [string]$entry.mod
        }
    } else {
        $label = Get-FallbackLabel $action
        $modSlug = Get-NamespaceName $action
        $unmapped.Add($action)
    }

    if (-not $groups.ContainsKey($groupId)) {
        Write-Warning "scripts/keybind-map.json uses unknown group '$groupId' for $action"
        $groupId = 'other'
    }

    $cap = $null
    if ($capIds.ContainsKey($parsed.Base)) {
        $cap = $capIds[$parsed.Base]
    }

    $baseMod = ''
    switch -Regex ($parsed.Base) {
        '^key\.keyboard\.(left|right)\.shift$' { $baseMod = 'Shift' }
        '^key\.keyboard\.(left|right)\.control$' { $baseMod = 'Ctrl' }
        '^key\.keyboard\.(left|right)\.alt$' { $baseMod = 'Alt' }
    }

    $bindings.Add([pscustomobject]@{
        Action = $action
        Label = $label
        Group = $groupId
        GroupTitle = Format-GroupName $groupId
        Color = [string]$groups[$groupId].color
        Mod = Resolve-ModName $modSlug
        KeyBase = $parsed.Base
        KeyName = Get-BaseName $parsed.Base
        Modifiers = [string[]]$parsed.Modifiers
        Binding = Format-Binding $parsed
        Cap = $cap
        IsCombo = [bool]$parsed.IsCombo
        BaseMod = $baseMod
    })
}

if ($unmapped.Count -gt 0) {
    Write-Output ('note: bindings without an entry in scripts/keybind-map.json: ' + (@($unmapped | Sort-Object) -join ', '))
}

$orderedBindings = @($bindings | Sort-Object -Property `
        @{ Expression = { $groupOrder[([string]$_.Group)] } }, `
        @{ Expression = { $_.Label.ToLowerInvariant() } }, `
        @{ Expression = { $_.Binding.ToLowerInvariant() } })

$collisionGroups = @($orderedBindings | Group-Object -Property Binding | Where-Object { $_.Count -gt 1 } | Sort-Object -Property Name)
$collisionBindings = @{}
foreach ($collision in $collisionGroups) {
    $collisionBindings[$collision.Name] = $collision.Count
}

$usedGroups = @()
foreach ($groupId in @($groups.Keys | Sort-Object { $groupOrder[$_] })) {
    if (@($orderedBindings | Where-Object { $_.Group -eq $groupId }).Count -gt 0) {
        $usedGroups += $groupId
    }
}

function New-LayoutKey([string]$id, [string]$label, [double]$units) {
    return [pscustomobject]@{ Id = $id; Label = $label; Units = $units }
}

$unit = 64
$gap = 6
$keyHeight = 60
$rowGap = 6
$pad = 24
$mainWidth = 15 * $unit + 14 * $gap
$numpadWidth = 4 * $unit + 3 * $gap
$numpadX = $pad + $mainWidth + 24
$mousePanelWidth = 260
$mousePanelHeight = 404
$mousePanelX = $numpadX + $numpadWidth + 24
$width = $mousePanelX + $mousePanelWidth + $pad

$legendItems = @()
foreach ($groupId in $usedGroups) {
    $title = [string]$groups[$groupId].title
    $legendItems += [pscustomobject]@{
        Title = $title
        Color = [string]$groups[$groupId].color
        Width = 22 + ($title.Length * 6.4)
    }
}
$legendRow = 0
$legendCursor = $pad
$legendRows = 1
foreach ($item in $legendItems) {
    if ($legendCursor -gt $pad -and ($legendCursor + $item.Width) -gt ($width - $pad)) {
        $legendRows++
        $legendCursor = $pad
    }
    $legendCursor = [int][Math]::Round($legendCursor + $item.Width + 16, 0)
}
$keyboardTop = [int]($legendRows * 22 + 34)

$caps = @{}
$mainRows = @(
    @(
        (New-LayoutKey 'Esc' 'Esc' 1),
        (New-LayoutKey 'F1' 'F1' 1),
        (New-LayoutKey 'F2' 'F2' 1),
        (New-LayoutKey 'F3' 'F3' 1),
        (New-LayoutKey 'F4' 'F4' 1),
        (New-LayoutKey 'F5' 'F5' 1),
        (New-LayoutKey 'F6' 'F6' 1),
        (New-LayoutKey 'F7' 'F7' 1),
        (New-LayoutKey 'F8' 'F8' 1),
        (New-LayoutKey 'F9' 'F9' 1),
        (New-LayoutKey 'F10' 'F10' 1),
        (New-LayoutKey 'F11' 'F11' 1),
        (New-LayoutKey 'F12' 'F12' 1)
    ),
    @(
        (New-LayoutKey 'Backtick' '`' 1),
        (New-LayoutKey '1' '1' 1),
        (New-LayoutKey '2' '2' 1),
        (New-LayoutKey '3' '3' 1),
        (New-LayoutKey '4' '4' 1),
        (New-LayoutKey '5' '5' 1),
        (New-LayoutKey '6' '6' 1),
        (New-LayoutKey '7' '7' 1),
        (New-LayoutKey '8' '8' 1),
        (New-LayoutKey '9' '9' 1),
        (New-LayoutKey '0' '0' 1),
        (New-LayoutKey 'Minus' '-' 1),
        (New-LayoutKey 'Equal' '=' 1),
        (New-LayoutKey 'Backspace' 'Backspace' 2)
    ),
    @(
        (New-LayoutKey 'Tab' 'Tab' 1.5),
        (New-LayoutKey 'Q' 'Q' 1),
        (New-LayoutKey 'W' 'W' 1),
        (New-LayoutKey 'E' 'E' 1),
        (New-LayoutKey 'R' 'R' 1),
        (New-LayoutKey 'T' 'T' 1),
        (New-LayoutKey 'Y' 'Y' 1),
        (New-LayoutKey 'U' 'U' 1),
        (New-LayoutKey 'I' 'I' 1),
        (New-LayoutKey 'O' 'O' 1),
        (New-LayoutKey 'P' 'P' 1),
        (New-LayoutKey 'LBracket' '[' 1),
        (New-LayoutKey 'RBracket' ']' 1),
        (New-LayoutKey 'Backslash' '\' 1.5)
    ),
    @(
        (New-LayoutKey 'CapsLock' 'Caps' 1.75),
        (New-LayoutKey 'A' 'A' 1),
        (New-LayoutKey 'S' 'S' 1),
        (New-LayoutKey 'D' 'D' 1),
        (New-LayoutKey 'F' 'F' 1),
        (New-LayoutKey 'G' 'G' 1),
        (New-LayoutKey 'H' 'H' 1),
        (New-LayoutKey 'J' 'J' 1),
        (New-LayoutKey 'K' 'K' 1),
        (New-LayoutKey 'L' 'L' 1),
        (New-LayoutKey 'Semicolon' ';' 1),
        (New-LayoutKey 'Apostrophe' "'" 1),
        (New-LayoutKey 'Enter' 'Enter' 2.25)
    ),
    @(
        (New-LayoutKey 'LShift' 'Shift' 2.25),
        (New-LayoutKey 'Z' 'Z' 1),
        (New-LayoutKey 'X' 'X' 1),
        (New-LayoutKey 'C' 'C' 1),
        (New-LayoutKey 'V' 'V' 1),
        (New-LayoutKey 'B' 'B' 1),
        (New-LayoutKey 'N' 'N' 1),
        (New-LayoutKey 'M' 'M' 1),
        (New-LayoutKey 'Comma' ',' 1),
        (New-LayoutKey 'Period' '.' 1),
        (New-LayoutKey 'Slash' '/' 1),
        (New-LayoutKey 'RShift' 'Shift' 2.75)
    ),
    @(
        (New-LayoutKey 'LCtrl' 'Ctrl' 1.25),
        (New-LayoutKey 'LWin' 'Win' 1.25),
        (New-LayoutKey 'LAlt' 'Alt' 1.25),
        (New-LayoutKey 'Space' 'Space' 6.25),
        (New-LayoutKey 'RAlt' 'Alt' 1.25),
        (New-LayoutKey 'RWin' 'Win' 1.25),
        (New-LayoutKey 'Menu' 'Menu' 1.25),
        (New-LayoutKey 'RCtrl' 'Ctrl' 1.25)
    )
)

$rowIndex = 0
foreach ($rowKeys in $mainRows) {
    $cursor = $pad
    foreach ($layoutKey in $rowKeys) {
        $keyWidth = $layoutKey.Units * $unit + ($layoutKey.Units - 1) * $gap
        $caps[$layoutKey.Id] = [pscustomobject]@{
            Id = $layoutKey.Id
            Label = $layoutKey.Label
            X = [int]$cursor
            Y = [int]($keyboardTop + $rowIndex * ($keyHeight + $rowGap))
            W = [int]$keyWidth
            H = $keyHeight
            Bindings = (New-Object System.Collections.Generic.List[object])
        }
        $cursor += $keyWidth + $gap
    }
    $rowIndex++
}

$numpadRows = @(
    @(
        (New-LayoutKey 'NumLock' 'Num' 1),
        (New-LayoutKey 'NumpadDivide' '/' 1),
        (New-LayoutKey 'NumpadMultiply' '*' 1),
        (New-LayoutKey 'NumpadSubtract' '-' 1)
    ),
    @(
        (New-LayoutKey 'Numpad7' '7' 1),
        (New-LayoutKey 'Numpad8' '8' 1),
        (New-LayoutKey 'Numpad9' '9' 1),
        (New-LayoutKey 'NumpadAdd' '+' 1)
    ),
    @(
        (New-LayoutKey 'Numpad4' '4' 1),
        (New-LayoutKey 'Numpad5' '5' 1),
        (New-LayoutKey 'Numpad6' '6' 1),
        $null
    ),
    @(
        (New-LayoutKey 'Numpad1' '1' 1),
        (New-LayoutKey 'Numpad2' '2' 1),
        (New-LayoutKey 'Numpad3' '3' 1),
        (New-LayoutKey 'NumpadEnter' 'Enter' 1)
    ),
    @(
        (New-LayoutKey 'Numpad0' '0' 2),
        (New-LayoutKey 'NumpadDecimal' '.' 1),
        $null
    )
)

$numpadRowIndex = 0
foreach ($rowKeys in $numpadRows) {
    $cursor = $numpadX
    foreach ($layoutKey in $rowKeys) {
        if ($null -eq $layoutKey) {
            $cursor += $unit + $gap
            continue
        }
        $keyWidth = $layoutKey.Units * $unit + ($layoutKey.Units - 1) * $gap
        $caps[$layoutKey.Id] = [pscustomobject]@{
            Id = $layoutKey.Id
            Label = $layoutKey.Label
            X = [int]$cursor
            Y = [int]($keyboardTop + ($numpadRowIndex + 1) * ($keyHeight + $rowGap))
            W = [int]$keyWidth
            H = $keyHeight
            Bindings = (New-Object System.Collections.Generic.List[object])
        }
        $cursor += $keyWidth + $gap
    }
    $numpadRowIndex++
}

$keyboardHeight = 6 * $keyHeight + 5 * $rowGap
$mousePanelY = $keyboardTop + 8

$mouseCapIds = @('MouseLeft', 'MouseMiddle', 'MouseRight', 'Mouse4', 'Mouse5')
$mouseCapLabels = @{
    MouseLeft = 'LMB'
    MouseMiddle = 'MMB'
    MouseRight = 'RMB'
    Mouse4 = 'MB4'
    Mouse5 = 'MB5'
}
foreach ($mouseCapId in $mouseCapIds) {
    $caps[$mouseCapId] = [pscustomobject]@{
        Id = $mouseCapId
        Label = $mouseCapLabels[$mouseCapId]
        X = 0
        Y = 0
        W = 0
        H = 0
        Bindings = (New-Object System.Collections.Generic.List[object])
    }
}

$unplaced = New-Object System.Collections.Generic.List[object]
foreach ($binding in $orderedBindings) {
    if ($binding.Cap -and $caps.ContainsKey([string]$binding.Cap)) {
        $caps[[string]$binding.Cap].Bindings.Add($binding)
    } else {
        $unplaced.Add($binding)
    }
}

$extraCaps = New-Object System.Collections.Generic.List[object]
$extraTop = $keyboardTop + $keyboardHeight + 28
$extraKeyWidth = 120
$extraKeyHeight = 48
$extrasPerRow = [int][Math]::Floor(($width - 2 * $pad + $gap) / ($extraKeyWidth + $gap))
if ($extrasPerRow -lt 1) { $extrasPerRow = 1 }
$extraRows = 0
if ($unplaced.Count -gt 0) {
    $extraGroups = @($unplaced | Group-Object -Property KeyBase | Sort-Object -Property Name)
    $extraRows = [int][Math]::Ceiling($extraGroups.Count / $extrasPerRow)
    for ($index = 0; $index -lt $extraGroups.Count; $index++) {
        $extraGroup = $extraGroups[$index]
        $column = $index % $extrasPerRow
        $row = [int][Math]::Floor($index / $extrasPerRow)
        $extraCap = [pscustomobject]@{
            Id = $extraGroup.Name
            Label = $extraGroup.Group[0].KeyName
            X = [int]($pad + $column * ($extraKeyWidth + $gap))
            Y = [int]($extraTop + 18 + $row * ($extraKeyHeight + $gap))
            W = $extraKeyWidth
            H = $extraKeyHeight
            Bindings = (New-Object System.Collections.Generic.List[object])
        }
        foreach ($binding in $extraGroup.Group) {
            $extraCap.Bindings.Add($binding)
        }
        $extraCaps.Add($extraCap)
    }
}

$height = [int][Math]::Max($keyboardTop + $keyboardHeight, $mousePanelY + $mousePanelHeight) + 40
if ($extraCaps.Count -gt 0) {
    $extraBottom = $extraTop + 18 + $extraRows * ($extraKeyHeight + $gap) + 30
    $height = [int][Math]::Max($height, $extraBottom + 20)
}

$svg = New-Object System.Text.StringBuilder

function Write-SvgLine([string]$line) {
    [void]$svg.Append($line)
    [void]$svg.Append("`n")
}

function Split-IntoLines([string]$text, [int]$maxChars, [int]$maxLines) {
    $words = $text -split '\s+'
    $result = New-Object System.Collections.Generic.List[string]
    $current = ''
    foreach ($word in $words) {
        if ($word.Length -gt $maxChars) {
            if ($current) {
                $result.Add($current)
                $current = ''
            }
            $result.Add($word)
            continue
        }
        $candidate = if ($current) { "$current $word" } else { $word }
        if ($candidate.Length -le $maxChars) {
            $current = $candidate
        } else {
            if ($current) {
                $result.Add($current)
            }
            $current = $word
        }
    }
    if ($current) {
        $result.Add($current)
    }
    if ($result.Count -gt $maxLines) {
        $kept = @($result | Select-Object -First $maxLines)
        $last = [string]$kept[$maxLines - 1]
        if ($last.Length -gt ($maxChars - 3)) {
            $last = $last.Substring(0, [Math]::Max(1, $maxChars - 3))
        }
        $kept[$maxLines - 1] = $last.TrimEnd() + '...'
        return @($kept)
    }
    return $result.ToArray()
}

function Write-KeyCap($cap) {
    $capBindings = [object[]]$cap.Bindings
    $hasCollision = $false
    foreach ($binding in $capBindings) {
        if ($collisionBindings.ContainsKey($binding.Binding)) {
            $hasCollision = $true
        }
    }

    $singleBindings = @($capBindings | Where-Object { -not $_.IsCombo } | Sort-Object { $_.Label.ToLowerInvariant() })
    $shown = @($singleBindings | Select-Object -First 1)

    $primary = $null
    if ($shown.Count -gt 0) {
        $primary = $shown[0]
    } elseif ($capBindings.Count -gt 0) {
        $primary = $capBindings[0]
    }

    $fill = '#1e293b'
    if ($null -ne $primary) {
        $fill = $primary.Color
    }
    $stroke = '#0b1220'
    $strokeWidth = '1.5'
    if ($hasCollision) {
        $stroke = '#f87171'
        $strokeWidth = '3'
    }

    $capTitle = [string]$cap.Label
    if ($capBindings.Count -gt 0) {
        $parts = @()
        foreach ($binding in $capBindings) {
            $parts += ('{0} ({1})' -f $binding.Label, $binding.Binding)
        }
        $capTitle += ': ' + ($parts -join '; ')
    }

    Write-SvgLine '  <g>'
    Write-SvgLine ('    <title>{0}</title>' -f (ConvertTo-HtmlText $capTitle))
    Write-SvgLine ('    <rect x="{0}" y="{1}" width="{2}" height="{3}" rx="7" fill="{4}" stroke="{5}" stroke-width="{6}"/>' -f $cap.X, $cap.Y, $cap.W, $cap.H, $fill, $stroke, $strokeWidth)

    if ($capBindings.Count -eq 0) {
        Write-SvgLine ('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="11" fill="#94a3b8">{2}</text>' -f ($cap.X + [int]($cap.W / 2)), ($cap.Y + [int]($cap.H / 2) + 4), (ConvertTo-HtmlText $cap.Label))
    } else {
        $keyNameY = $cap.Y + 15
        if ($cap.H -lt 56) {
            $keyNameY = $cap.Y + 13
        }
        Write-SvgLine ('    <text x="{0}" y="{1}" font-family="Segoe UI, Arial, sans-serif" font-size="9" fill="#ffffff" fill-opacity="0.72">{2}</text>' -f ($cap.X + 7), $keyNameY, (ConvertTo-HtmlText $cap.Label))

        $maxChars = [int][Math]::Floor(($cap.W - 12) / 4.5)
        if ($maxChars -lt 6) { $maxChars = 6 }
        $maxLines = [int][Math]::Floor(($cap.H - 24) / 11)
        if ($maxLines -lt 1) { $maxLines = 1 }

        if ($shown.Count -gt 0) {
            $labelLines = @(Split-IntoLines $shown[0].Label $maxChars $maxLines)
            $lineIndex = 0
            foreach ($labelLine in $labelLines) {
                if ($lineIndex -ge $maxLines) { break }
                $baseline = $cap.Y + 30 + $lineIndex * 11
                Write-SvgLine ('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="9.5" font-weight="600" fill="#ffffff">{2}</text>' -f ($cap.X + [int]($cap.W / 2)), $baseline, (ConvertTo-HtmlText $labelLine))
                $lineIndex++
            }
        } else {
            $comboCount = @($capBindings | Where-Object { $_.IsCombo }).Count
            $comboText = 'combo'
            if ($comboCount -gt 1) {
                $comboText = "$comboCount combos"
            }
            Write-SvgLine ('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="9" font-style="italic" fill="#e2e8f0" fill-opacity="0.8">{2}</text>' -f ($cap.X + [int]($cap.W / 2)), ($cap.Y + 38), (ConvertTo-HtmlText $comboText))
        }

        $extraCount = $capBindings.Count - $shown.Count
        if ($hasCollision) {
            $badgeX = $cap.X + $cap.W - 20
            $badgeY = $cap.Y + 4
            Write-SvgLine ('    <rect x="{0}" y="{1}" width="16" height="12" rx="3" fill="#dc2626"/>' -f $badgeX, $badgeY)
            Write-SvgLine ('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="9" font-weight="700" fill="#ffffff">!</text>' -f ($badgeX + 8), ($badgeY + 10))
        } elseif ($extraCount -gt 0 -and $shown.Count -gt 0) {
            $badgeX = $cap.X + $cap.W - 24
            $badgeY = $cap.Y + 4
            Write-SvgLine ('    <rect x="{0}" y="{1}" width="20" height="12" rx="3" fill="#0b1220" fill-opacity="0.75"/>' -f $badgeX, $badgeY)
            Write-SvgLine ('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="8" font-weight="700" fill="#ffffff">+{2}</text>' -f ($badgeX + 10), ($badgeY + 10), $extraCount)
        }
    }

    Write-SvgLine '  </g>'
}

    function Get-MouseActionText([string]$capId) {
        $items = [object[]]$caps[$capId].Bindings
        if ($items.Count -eq 0) {
            return 'Unbound'
        }
        $labels = @()
        foreach ($item in $items) {
            $labels += [string]$item.Label
        }
        return ($labels -join ' / ')
    }

    function Get-MouseFill([string]$capId) {
        $items = [object[]]$caps[$capId].Bindings
        if ($items.Count -eq 0) {
            return '#1e293b'
        }
        return [string]$items[0].Color
    }

    function Test-MouseCapCollision([string]$capId) {
        foreach ($item in [object[]]$caps[$capId].Bindings) {
            if ($collisionBindings.ContainsKey($item.Binding)) {
                return $true
            }
        }
        return $false
    }

    function Get-MouseTitleText([string]$capId) {
        $label = [string]$mouseCapLabels[$capId]
        $items = [object[]]$caps[$capId].Bindings
        if ($items.Count -eq 0) {
            return "$label (unbound)"
        }
        $parts = @()
        foreach ($item in $items) {
            $parts += ('{0} ({1})' -f $item.Label, $item.Binding)
        }
        return ($label + ': ' + ($parts -join '; '))
    }

    $mousePanelLines = New-Object System.Collections.Generic.List[string]
    $mousePanelLines.Add('<text x="10" y="14" font-family="Segoe UI, Arial, sans-serif" font-size="13" fill="#cbd5e1">Mouse</text>')
    $mousePanelLines.Add('<path d="M14,150 C14,70 45,26 114,26 C183,26 214,70 214,150 L214,235 C214,300 180,326 114,326 C48,326 14,300 14,235 Z" fill="#111c2e" stroke="#334155" stroke-width="2"/>')

    foreach ($button in @(
            @{ Cap = 'MouseLeft'; Label = 'LMB'; X = 24; Y = 36; W = 86; H = 126; ActionY = 104 },
            @{ Cap = 'MouseRight'; Label = 'RMB'; X = 114; Y = 36; W = 86; H = 126; ActionY = 98 }
        )) {
        $capId = [string]$button.Cap
        $fill = Get-MouseFill $capId
        $stroke = '#0b1220'
        $strokeWidth = '1.5'
        if (Test-MouseCapCollision $capId) {
            $stroke = '#f87171'
            $strokeWidth = '3'
        }
        $centerX = $button.X + [int]($button.W / 2)
        $mousePanelLines.Add(('  <g><title>{0}</title>' -f (ConvertTo-HtmlText (Get-MouseTitleText $capId))))
        $mousePanelLines.Add(('    <rect x="{0}" y="{1}" width="{2}" height="{3}" rx="40" fill="{4}" stroke="{5}" stroke-width="{6}"/>' -f $button.X, $button.Y, $button.W, $button.H, $fill, $stroke, $strokeWidth))
        $mousePanelLines.Add(('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="8.5" fill="#ffffff" fill-opacity="0.7">{2}</text>' -f $centerX, ($button.Y + 18), $button.Label))
        $actionLines = @(Split-IntoLines (Get-MouseActionText $capId) 12 2)
        $lineIndex = 0
        foreach ($actionLine in $actionLines) {
            $mousePanelLines.Add(('    <text x="{0}" y="{1}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="11" font-weight="600" fill="#ffffff">{2}</text>' -f $centerX, ($button.ActionY + $lineIndex * 13), (ConvertTo-HtmlText $actionLine)))
            $lineIndex++
        }
        $mousePanelLines.Add('  </g>')
    }

    $mousePanelLines.Add(('  <g><title>{0}</title>' -f (ConvertTo-HtmlText (Get-MouseTitleText 'MouseMiddle'))))
    $mousePanelLines.Add('    <rect x="107" y="48" width="14" height="46" rx="7" fill="#475569" stroke="#0b1220" stroke-width="1.5"/>')
    $mousePanelLines.Add('  </g>')

    foreach ($side in @(
            @{ Cap = 'Mouse5'; Y = 178 },
            @{ Cap = 'Mouse4'; Y = 232 }
        )) {
        $capId = [string]$side.Cap
        $fill = Get-MouseFill $capId
        $stroke = '#0b1220'
        $strokeWidth = '1.5'
        if (Test-MouseCapCollision $capId) {
            $stroke = '#f87171'
            $strokeWidth = '3'
        }
        $mousePanelLines.Add(('  <g><title>{0}</title>' -f (ConvertTo-HtmlText (Get-MouseTitleText $capId))))
        $mousePanelLines.Add(('    <rect x="24" y="{0}" width="38" height="44" rx="8" fill="{1}" stroke="{2}" stroke-width="{3}"/>' -f $side.Y, $fill, $stroke, $strokeWidth))
        $mousePanelLines.Add(('    <text x="43" y="{0}" text-anchor="middle" font-family="Segoe UI, Arial, sans-serif" font-size="8" fill="#ffffff" fill-opacity="0.75">{1}</text>' -f ($side.Y + 26), $mouseCapLabels[$capId]))
        $mousePanelLines.Add('  </g>')
    }

    foreach ($caption in @(
            @{ Cap = 'MouseLeft'; X = 10; Y = 350; Text = 'LMB' },
            @{ Cap = 'MouseRight'; X = 134; Y = 350; Text = 'RMB' },
            @{ Cap = 'MouseMiddle'; X = 10; Y = 370; Text = 'MMB' },
            @{ Cap = 'Mouse4'; X = 134; Y = 370; Text = 'MB4' },
            @{ Cap = 'Mouse5'; X = 10; Y = 390; Text = 'MB5' }
        )) {
        $capId = [string]$caption.Cap
        $fill = Get-MouseFill $capId
        $text = '{0} {1}' -f $caption.Text, (Get-MouseActionText $capId)
        $mousePanelLines.Add(('  <rect x="{0}" y="{1}" width="8" height="8" rx="2" fill="{2}"/>' -f $caption.X, ($caption.Y - 8), $fill))
        $mousePanelLines.Add(('  <text x="{0}" y="{1}" font-family="Segoe UI, Arial, sans-serif" font-size="10.5" fill="#cbd5e1">{2}</text>' -f ($caption.X + 13), $caption.Y, (ConvertTo-HtmlText $text)))
    }

Write-SvgLine '<?xml version="1.0" encoding="UTF-8"?>'
Write-SvgLine ('<svg xmlns="http://www.w3.org/2000/svg" width="{0}" height="{1}" viewBox="0 0 {0} {1}" role="img" aria-labelledby="keybind-title keybind-desc">' -f $width, $height)
Write-SvgLine '  <title id="keybind-title">Foursworn keybind map</title>'
Write-SvgLine ('  <desc id="keybind-desc">{0} bindings. Coloured keys are labelled with their action; a red outline means two bindings share one combination.</desc>' -f $orderedBindings.Count)
Write-SvgLine '  <rect width="100%" height="100%" fill="#0f172a"/>'

$legendRow = 0
$legendCursor = $pad
foreach ($item in $legendItems) {
    if ($legendCursor -gt $pad -and ($legendCursor + $item.Width) -gt ($width - $pad)) {
        $legendRow++
        $legendCursor = $pad
    }
    $legendY = 22 + $legendRow * 22
    $legendCursor = [int][Math]::Round($legendCursor, 0)
    Write-SvgLine ('  <rect x="{0}" y="{1}" width="14" height="14" rx="3" fill="{2}"/>' -f $legendCursor, $legendY, $item.Color)
    Write-SvgLine ('  <text x="{0}" y="{1}" font-family="Segoe UI, Arial, sans-serif" font-size="11" fill="#cbd5e1">{2}</text>' -f ($legendCursor + 20), ($legendY + 11), (ConvertTo-HtmlText $item.Title))
    $legendCursor = [int][Math]::Round($legendCursor + $item.Width + 16, 0)
}

foreach ($capId in @($caps.Keys | Where-Object { $mouseCapIds -notcontains $_ } | Sort-Object)) {
    Write-KeyCap $caps[$capId]
}

Write-SvgLine ('  <g transform="translate({0},{1})">' -f $mousePanelX, $mousePanelY)
foreach ($mouseLine in $mousePanelLines) {
    Write-SvgLine ('    ' + $mouseLine)
}
Write-SvgLine '  </g>'

if ($extraCaps.Count -gt 0) {
    Write-SvgLine ('  <text x="{0}" y="{1}" font-family="Segoe UI, Arial, sans-serif" font-size="11" fill="#cbd5e1">Other keys</text>' -f $pad, ($extraTop + 2))
    foreach ($extraCap in $extraCaps) {
        Write-KeyCap $extraCap
    }
}

$boundCapCount = @($caps.Values | Where-Object { $_.Bindings.Count -gt 0 }).Count
$summary = '{0} bindings on {1} keys, {2} colliding combinations. Generated from config/defaultoptions/keybindings.txt - do not edit by hand.' -f $orderedBindings.Count, $boundCapCount, $collisionGroups.Count
Write-SvgLine ('  <text x="{0}" y="{1}" font-family="Segoe UI, Arial, sans-serif" font-size="10" fill="#94a3b8">{2}</text>' -f $pad, ($height - 14), (ConvertTo-HtmlText $summary))
Write-SvgLine '</svg>'

$markdown = New-Object System.Collections.Generic.List[string]
$markdown.Add('# Keybinds')
$markdown.Add('')
$markdown.Add('<!-- Generated by scripts/generate-keybind-map.ps1 from config/defaultoptions/keybindings.txt. Do not edit by hand. -->')
$markdown.Add('')
$markdown.Add('The pack ships this layout in [config/defaultoptions/keybindings.txt](../config/defaultoptions/keybindings.txt):')
$markdown.Add('Default Options applies it on a fresh install. The page is')
$markdown.Add('generated from that file, so it cannot drift: change a binding there, run')
$markdown.Add('`.\scripts\generate-keybind-map.ps1`, and the picture and the tables follow.')
$markdown.Add('')
$markdown.Add('![Foursworn keybind map](keybinds.svg)')
$markdown.Add('')
$markdown.Add("`[Open the interactive keyboard`]($pageUrl): click Ctrl, Alt or Shift to see")
$markdown.Add('every binding that combines with it. It is generated as well and needs JavaScript;')
$markdown.Add('the picture above stays the static view for GitHub, where a `.html` file only ever')
$markdown.Add('opens as source.')
$markdown.Add('')
$markdown.Add(('{0} bindings, {1} of them with a modifier, {2} colliding combinations.' -f $orderedBindings.Count, @($orderedBindings | Where-Object { $_.IsCombo }).Count, $collisionGroups.Count))
$markdown.Add('The picture labels single-key bindings and outlines a key in red when two')
$markdown.Add('bindings share the same combination; modifier bindings are listed under')
$markdown.Add('[Combinations](#combinations) because one key cap cannot show them. Untouched vanilla')
$markdown.Add('defaults and unbound keys are filtered out, except LMB, RMB and MMB, which keep their')
$markdown.Add('vanilla actions so the mouse panel is complete. Labels, groups and mod names come from')
$markdown.Add('[scripts/keybind-map.json](../scripts/keybind-map.json).')
$markdown.Add('')
$markdown.Add('## Bindings')

foreach ($groupId in $usedGroups) {
    $groupBindings = @($orderedBindings | Where-Object { $_.Group -eq $groupId })
    if ($groupBindings.Count -eq 0) {
        continue
    }
    $markdown.Add('')
    $markdown.Add('### ' + (Format-TableCell ([string]$groups[$groupId].title)))
    $markdown.Add('')
    $markdown.Add('| Action | Binding | Mod |')
    $markdown.Add('| --- | --- | --- |')
    foreach ($binding in $groupBindings) {
        $modText = $binding.Mod
        if (-not $modText) { $modText = '-' }
        $markdown.Add(('| {0} | {1} | {2} |' -f (Format-TableCell $binding.Label), (Format-CodeSpan $binding.Binding), (Format-TableCell $modText)))
    }
}

$comboBindings = @($orderedBindings | Where-Object { $_.IsCombo } | Sort-Object { $_.Binding.ToLowerInvariant() }, { $_.Label.ToLowerInvariant() })
$markdown.Add('')
$markdown.Add('## Combinations')
$markdown.Add('')
if ($comboBindings.Count -eq 0) {
    $markdown.Add('No binding in the pack uses a modifier.')
} else {
    $markdown.Add('A single key cap cannot show these, so they are listed separately.')
    $markdown.Add('')
    $markdown.Add('| Binding | Action | Mod |')
    $markdown.Add('| --- | --- | --- |')
    foreach ($binding in $comboBindings) {
        $modText = $binding.Mod
        if (-not $modText) { $modText = '-' }
        $markdown.Add(('| {0} | {1} | {2} |' -f (Format-CodeSpan $binding.Binding), (Format-TableCell $binding.Label), (Format-TableCell $modText)))
    }
}

$collisionRows = @($orderedBindings | Where-Object { $collisionBindings.ContainsKey($_.Binding) } | Sort-Object { $_.Binding.ToLowerInvariant() }, { $_.Label.ToLowerInvariant() })
$markdown.Add('')
$markdown.Add('## Collisions')
$markdown.Add('')
if ($collisionRows.Count -eq 0) {
    $markdown.Add('No two pack bindings share a combination.')
} else {
    $markdown.Add('Two pack bindings share the combination below. Vanilla defaults are filtered from this')
    $markdown.Add('page except the three mouse buttons, so a pack binding can still land on a key vanilla')
    $markdown.Add('uses; check the controls screen before moving one.')
    $markdown.Add('')
    $markdown.Add('| Binding | Action | Mod |')
    $markdown.Add('| --- | --- | --- |')
    foreach ($binding in $collisionRows) {
        $modText = $binding.Mod
        if (-not $modText) { $modText = '-' }
        $markdown.Add(('| {0} | {1} | {2} |' -f (Format-CodeSpan $binding.Binding), (Format-TableCell $binding.Label), (Format-TableCell $modText)))
    }
}

$markdownText = ($markdown -join "`n") + "`n"
$svgText = $svg.ToString()

function Format-HtmlBindingAttributes($binding) {
    $mods = ''
    if ($binding.Modifiers.Count -gt 0) {
        $mods = $binding.Modifiers -join ' '
    }
    $combo = 'false'
    if ($binding.IsCombo) {
        $combo = 'true'
    }
    return ('data-mods="{0}" data-combo="{1}" data-binding="{2}" data-base-mod="{3}"' -f (ConvertTo-HtmlText $mods), $combo, (ConvertTo-HtmlText $binding.Binding), (ConvertTo-HtmlText $binding.BaseMod))
}

function Add-HtmlKey($lines, $cap, [int]$offsetY) {
    $capBindings = [object[]]$cap.Bindings
    $ordered = @($capBindings | Sort-Object -Property `
            @{ Expression = { [int]$_.IsCombo } }, `
            @{ Expression = { $_.Label.ToLowerInvariant() } }, `
            @{ Expression = { $_.Binding.ToLowerInvariant() } })

    $primary = $null
    if ($ordered.Count -gt 0) {
        $primary = $ordered[0]
    }

    $classes = 'key'
    if ($ordered.Count -eq 0) {
        $classes += ' empty'
    }
    $collision = $false
    foreach ($binding in $ordered) {
        if ($collisionBindings.ContainsKey($binding.Binding)) {
            $collision = $true
        }
    }
    if ($collision) {
        $classes += ' collision'
    }

    $style = 'left:{0}px;top:{1}px;width:{2}px;height:{3}px;' -f $cap.X, ($cap.Y - $offsetY), $cap.W, $cap.H
    if ($null -ne $primary) {
        $style += 'background:{0};' -f $primary.Color
    }

    $lines.Add(('    <div class="{0}" data-key="{1}" style="{2}">' -f $classes, (ConvertTo-HtmlText ([string]$cap.Id)), $style))
    $lines.Add(('      <span class="keyname">{0}</span>' -f (ConvertTo-HtmlText ([string]$cap.Label))))
    $lines.Add('      <div class="labels">')
    foreach ($binding in $ordered) {
        $visibleClass = ''
        if (-not $binding.IsCombo) {
            $visibleClass = ' visible'
        }
        $modText = '-'
        if ($binding.Mod) {
            $modText = $binding.Mod
        }
        $title = '{0} ({1}) - {2}' -f $binding.Label, $binding.Binding, $modText
        $lines.Add(('        <span class="binding{0}" {1} title="{2}"><b>{3}</b><em>{4}</em></span>' -f $visibleClass, (Format-HtmlBindingAttributes $binding), (ConvertTo-HtmlText $title), (ConvertTo-HtmlText $binding.Label), (ConvertTo-HtmlText $binding.Binding)))
    }
    if ($ordered.Count -gt 0 -and @($ordered | Where-Object { -not $_.IsCombo }).Count -eq 0) {
        $comboText = 'combo'
        if ($ordered.Count -gt 1) {
            $comboText = "$($ordered.Count) combos"
        }
        $lines.Add(('        <span class="combo-hint">{0}</span>' -f $comboText))
    }
    $lines.Add('      </div>')
    $lines.Add('      <span class="badge" aria-hidden="true">!</span>')
    $lines.Add('    </div>')
}

$html = New-Object System.Collections.Generic.List[string]
$html.Add('<!DOCTYPE html>')
$html.Add('<html lang="en">')
$html.Add('<head>')
$html.Add('<meta charset="utf-8">')
$html.Add('<meta name="viewport" content="width=device-width, initial-scale=1">')
$html.Add('<title>Foursworn keybind map</title>')
$html.Add('<style>')
foreach ($cssLine in @(
        ':root { color-scheme: dark; }',
        '* { box-sizing: border-box; }',
        'body { margin: 0; background: #0f172a; color: #e2e8f0; font-family: "Segoe UI", Arial, sans-serif; }',
        'header { padding: 24px 24px 0; max-width: 1100px; }',
        'h1 { margin: 0 0 8px; font-size: 26px; }',
        'header p { margin: 0 0 12px; color: #cbd5e1; line-height: 1.55; max-width: 82ch; }',
        '.filters { display: flex; flex-wrap: wrap; gap: 8px; margin: 16px 0 10px; }',
        '.filters button { font: inherit; font-size: 14px; color: #e2e8f0; background: #1e293b; border: 1px solid #334155; border-radius: 999px; padding: 8px 18px; cursor: pointer; }',
        '.filters button:hover { border-color: #60a5fa; }',
        '.filters button[aria-pressed="true"] { background: #1d4ed8; border-color: #60a5fa; color: #fff; }',
        '#status { margin: 0 0 8px; color: #94a3b8; font-size: 14px; min-height: 20px; }',
        '.legend { list-style: none; display: flex; flex-wrap: wrap; gap: 6px 18px; margin: 0; padding: 8px 24px 0; font-size: 12px; color: #cbd5e1; }',
        '.legend li { display: flex; align-items: center; gap: 7px; }',
        '.legend i { display: inline-block; width: 13px; height: 13px; border-radius: 3px; }',
        '.board-wrap { overflow-x: auto; padding: 16px 24px 24px; }',
        '.board { position: relative; margin: 0 auto; }',
        '.key { position: absolute; display: flex; flex-direction: column; justify-content: space-between; overflow: hidden; padding: 4px 6px; background: #1e293b; border: 1px solid #0b1220; border-radius: 7px; }',
        '.key .keyname { overflow: hidden; color: rgba(255,255,255,.72); font-size: 9px; line-height: 1; white-space: nowrap; }',
        '.key .labels { display: flex; flex: 1; flex-direction: column; justify-content: center; gap: 1px; min-height: 0; }',
        '.key .binding { display: none; font-size: 8.5px; line-height: 1.15; text-align: center; overflow-wrap: anywhere; }',
        '.key .binding.visible { display: block; }',
        '.key .binding b { display: block; font-weight: 600; }',
        '.key .binding em { display: none; color: rgba(255,255,255,.8); font-size: 7.5px; font-style: normal; }',
        '.combo-hint { color: rgba(255,255,255,.85); font-size: 8.5px; font-style: italic; text-align: center; }',
        '.board.filtering .combo-hint { display: none; }',
        '.board.filtering .binding em { display: block; }',
        '.board.filtering .key.many .binding em { display: none; }',
        '.key.empty .labels { display: none; }',
        '.board.filtering .key.muted { background: #16202f !important; }',
        '.key.many .binding { font-size: 7.5px; line-height: 1.05; }',
        '.key.many .labels { justify-content: flex-start; padding-top: 2px; }',
        '.key.collision { outline: 3px solid #f87171; outline-offset: -3px; }',
        '.badge { position: absolute; top: 4px; right: 4px; display: none; width: 15px; height: 13px; border-radius: 3px; background: #dc2626; color: #fff; font-size: 9px; font-weight: 700; line-height: 13px; text-align: center; }',
        '.key.collision .badge { display: block; }',
        '.key.many .badge { display: none; }',
        '.caption { position: absolute; color: #94a3b8; font-size: 10px; }',
        '.mouse-panel { position: absolute; }',
        '.board.filtering .mouse-panel { opacity: 0.35; }',
        '.tables { max-width: 1100px; padding: 0 24px 48px; }',
        '.tables h2 { margin: 28px 0 8px; font-size: 20px; }',
        '.tables h3 { margin: 20px 0 6px; font-size: 15px; color: #cbd5e1; }',
        '.table-wrap { overflow-x: auto; }',
        'table { width: 100%; border-collapse: collapse; font-size: 13px; }',
        'th, td { padding: 6px 10px; border-bottom: 1px solid #1e293b; text-align: left; }',
        'th { color: #94a3b8; font-weight: 600; }',
        'code { padding: 1px 5px; border-radius: 4px; background: #1e293b; font-size: 12px; }',
        '.table-group[hidden] { display: none; }'
    )) {
    $html.Add('  ' + $cssLine)
}
$html.Add('</style>')
$html.Add('</head>')
$html.Add('<body>')
$html.Add('<header>')
$html.Add('<h1>Foursworn keybinds</h1>')
$html.Add('<p>Generated from <code>config/defaultoptions/keybindings.txt</code> by <code>scripts/generate-keybind-map.ps1</code>. The page starts with the single-key bindings; pick a modifier to see every binding that uses it, including the combinations a key cap cannot show. LMB, RMB and MMB keep their vanilla actions so the mouse panel is complete; a red outline marks two bindings on one combination.</p>')
$html.Add('<div class="filters" role="group" aria-label="Filter by modifier">')
$html.Add('  <button type="button" data-mod="" aria-pressed="true">All</button>')
$html.Add('  <button type="button" data-mod="Ctrl" aria-pressed="false">Ctrl</button>')
$html.Add('  <button type="button" data-mod="Alt" aria-pressed="false">Alt</button>')
$html.Add('  <button type="button" data-mod="Shift" aria-pressed="false">Shift</button>')
$html.Add('</div>')
$html.Add('<noscript><p>The filters need JavaScript; the tables below still list every binding.</p></noscript>')
$html.Add('<p id="status" aria-live="polite">Showing single-key bindings. Pick Ctrl, Alt or Shift to see what combines with it.</p>')
$html.Add('</header>')

$html.Add('<ul class="legend">')
foreach ($groupId in $usedGroups) {
    $html.Add(('  <li><i style="background:{0}"></i>{1}</li>' -f [string]$groups[$groupId].color, (ConvertTo-HtmlText ([string]$groups[$groupId].title))))
}
$html.Add('</ul>')

$maxBottom = 0
foreach ($cap in $caps.Values) {
    if (($cap.Y + $cap.H) -gt $maxBottom) {
        $maxBottom = $cap.Y + $cap.H
    }
}
foreach ($extraCap in $extraCaps) {
    if (($extraCap.Y + $extraCap.H) -gt $maxBottom) {
        $maxBottom = $extraCap.Y + $extraCap.H
    }
}
if (($mousePanelY + $mousePanelHeight) -gt $maxBottom) {
    $maxBottom = $mousePanelY + $mousePanelHeight
}
$boardHeight = [int]($maxBottom - $keyboardTop + 16)

$html.Add('<div class="board-wrap">')
$html.Add(('  <div class="board" id="board" style="width:{0}px;height:{1}px">' -f $width, $boardHeight))
if ($extraCaps.Count -gt 0) {
    $html.Add(('    <span class="caption" style="left:{0}px;top:{1}px">Other keys</span>' -f $pad, ($extraTop - $keyboardTop)))
}
foreach ($cap in @($caps.Values | Where-Object { $mouseCapIds -notcontains $_.Id } | Sort-Object -Property Y, X)) {
    Add-HtmlKey $html $cap $keyboardTop
}
foreach ($extraCap in @($extraCaps | Sort-Object -Property Y, X)) {
    Add-HtmlKey $html $extraCap $keyboardTop
}
$html.Add(('    <div class="mouse-panel" style="left:{0}px;top:{1}px">' -f $mousePanelX, ($mousePanelY - $keyboardTop)))
$html.Add(('      <svg width="{0}" height="{1}" viewBox="0 0 {0} {1}" role="img" aria-label="Mouse buttons">' -f $mousePanelWidth, $mousePanelHeight))
foreach ($mouseLine in $mousePanelLines) {
    $html.Add('        ' + $mouseLine)
}
$html.Add('      </svg>')
$html.Add('    </div>')
$html.Add('  </div>')
$html.Add('</div>')

$html.Add('<main class="tables">')
$html.Add('<h2 id="bindings">Bindings</h2>')
foreach ($groupId in $usedGroups) {
    $groupBindings = @($orderedBindings | Where-Object { $_.Group -eq $groupId })
    if ($groupBindings.Count -eq 0) {
        continue
    }
    $html.Add(('  <section class="table-group" data-group="{0}">' -f $groupId))
    $html.Add(('    <h3>{0}</h3>' -f (ConvertTo-HtmlText ([string]$groups[$groupId].title))))
    $html.Add('    <div class="table-wrap"><table>')
    $html.Add('      <thead><tr><th>Action</th><th>Binding</th><th>Mod</th></tr></thead>')
    $html.Add('      <tbody>')
    foreach ($binding in $groupBindings) {
        $modText = $binding.Mod
        if (-not $modText) { $modText = '-' }
        $html.Add(('        <tr {0}><td>{1}</td><td><code>{2}</code></td><td>{3}</td></tr>' -f (Format-HtmlBindingAttributes $binding), (ConvertTo-HtmlText $binding.Label), (ConvertTo-HtmlText $binding.Binding), (ConvertTo-HtmlText $modText)))
    }
    $html.Add('      </tbody>')
    $html.Add('    </table></div>')
    $html.Add('  </section>')
}

$html.Add('<section class="table-group" data-table="combinations">')
$html.Add('<h2 id="combinations">Combinations</h2>')
if ($comboBindings.Count -eq 0) {
    $html.Add('<p>No binding in the pack uses a modifier.</p>')
} else {
    $html.Add('<p>A single key cap cannot show these, so they are listed separately.</p>')
    $html.Add('<div class="table-wrap"><table>')
    $html.Add('  <thead><tr><th>Binding</th><th>Action</th><th>Mod</th></tr></thead>')
    $html.Add('  <tbody>')
    foreach ($binding in $comboBindings) {
        $modText = $binding.Mod
        if (-not $modText) { $modText = '-' }
        $html.Add(('    <tr {0}><td><code>{1}</code></td><td>{2}</td><td>{3}</td></tr>' -f (Format-HtmlBindingAttributes $binding), (ConvertTo-HtmlText $binding.Binding), (ConvertTo-HtmlText $binding.Label), (ConvertTo-HtmlText $modText)))
    }
    $html.Add('  </tbody>')
    $html.Add('</table></div>')
}
$html.Add('</section>')

$html.Add('<section class="table-group" data-table="collisions">')
$html.Add('<h2 id="collisions">Collisions</h2>')
if ($collisionRows.Count -eq 0) {
    $html.Add('<p>No two pack bindings share a combination.</p>')
} else {
    $html.Add('<p>Two pack bindings share the combination below. Vanilla defaults are filtered from this page except the three mouse buttons, so a pack binding can still land on a key vanilla uses; check the controls screen before moving one.</p>')
    $html.Add('<div class="table-wrap"><table>')
    $html.Add('  <thead><tr><th>Binding</th><th>Action</th><th>Mod</th></tr></thead>')
    $html.Add('  <tbody>')
    foreach ($binding in $collisionRows) {
        $modText = $binding.Mod
        if (-not $modText) { $modText = '-' }
        $html.Add(('    <tr {0}><td><code>{1}</code></td><td>{2}</td><td>{3}</td></tr>' -f (Format-HtmlBindingAttributes $binding), (ConvertTo-HtmlText $binding.Binding), (ConvertTo-HtmlText $binding.Label), (ConvertTo-HtmlText $modText)))
    }
    $html.Add('  </tbody>')
    $html.Add('</table></div>')
}
$html.Add('</section>')
$html.Add('</main>')

$html.Add('<script>')
foreach ($scriptLine in @(
        '(function () {',
        '  var buttons = Array.prototype.slice.call(document.querySelectorAll(".filters button"));',
        '  var keys = Array.prototype.slice.call(document.querySelectorAll(".key"));',
        '  var bindings = Array.prototype.slice.call(document.querySelectorAll(".key .binding"));',
        '  var rows = Array.prototype.slice.call(document.querySelectorAll("table tr[data-binding]"));',
        '  var sections = Array.prototype.slice.call(document.querySelectorAll(".table-group"));',
        '  var board = document.getElementById("board");',
        '  var status = document.getElementById("status");',
        '  var active = [];',
        '',
        '  function modifiers(element) {',
        '    var mods = (element.getAttribute("data-mods") || "").split(" ").filter(Boolean);',
        '    var base = element.getAttribute("data-base-mod") || "";',
        '    if (base) { mods.push(base); }',
        '    return mods;',
        '  }',
        '',
        '  function matches(element, includeCombos) {',
        '    if (active.length === 0) {',
        '      return includeCombos || element.getAttribute("data-combo") !== "true";',
        '    }',
        '    var mods = modifiers(element);',
        '    return active.every(function (mod) { return mods.indexOf(mod) !== -1; });',
        '  }',
        '',
        '  function apply() {',
        '    board.classList.toggle("filtering", active.length > 0);',
        '    var counts = {};',
        '    var shown = 0;',
        '    bindings.forEach(function (binding) {',
        '      var visible = matches(binding, false);',
        '      binding.classList.toggle("visible", visible);',
        '      if (visible) {',
        '        shown++;',
        '        var id = binding.getAttribute("data-binding");',
        '        counts[id] = (counts[id] || 0) + 1;',
        '      }',
        '    });',
        '    keys.forEach(function (key) {',
        '      var visible = key.querySelectorAll(".binding.visible");',
        '      key.classList.toggle("empty", key.querySelectorAll(".binding").length === 0);',
        '      key.classList.toggle("muted", visible.length === 0);',
        '      var collision = false;',
        '      Array.prototype.forEach.call(visible, function (binding) {',
        '        var id = binding.getAttribute("data-binding");',
        '        if ((counts[id] || 0) > 1) { collision = true; }',
        '      });',
        '      key.classList.toggle("collision", collision);',
        '      key.classList.toggle("many", visible.length > 1);',
        '    });',
        '    rows.forEach(function (row) {',
        '      row.hidden = !matches(row, true);',
        '    });',
        '    sections.forEach(function (section) {',
        '      section.hidden = section.querySelectorAll("tbody tr:not([hidden])").length === 0;',
        '    });',
        '    if (active.length === 0) {',
        '      status.textContent = "Showing single-key bindings. Pick Ctrl, Alt or Shift to see what combines with it.";',
        '    } else {',
        '      status.textContent = "Showing " + shown + " binding" + (shown === 1 ? "" : "s") + " involving " + active.join(" + ") + ".";',
        '    }',
        '  }',
        '',
        '  buttons.forEach(function (button) {',
        '    button.addEventListener("click", function () {',
        '      var mod = button.getAttribute("data-mod");',
        '      if (!mod) {',
        '        active = [];',
        '      } else {',
        '        var index = active.indexOf(mod);',
        '        if (index === -1) { active.push(mod); } else { active.splice(index, 1); }',
        '      }',
        '      buttons.forEach(function (other) {',
        '        var otherMod = other.getAttribute("data-mod");',
        '        var pressed = otherMod ? active.indexOf(otherMod) !== -1 : active.length === 0;',
        '        other.setAttribute("aria-pressed", pressed ? "true" : "false");',
        '      });',
        '      apply();',
        '    });',
        '  });',
        '  apply();',
        '})();'
    )) {
    $html.Add('  ' + $scriptLine)
}
$html.Add('</script>')
$html.Add('</body>')
$html.Add('</html>')

$htmlText = ($html -join "`n") + "`n"

$staleFiles = New-Object System.Collections.Generic.List[string]
function Save-GeneratedFile([string]$path, [string]$content) {
    $normalized = ($content -replace "`r`n", "`n")
    if (-not $normalized.EndsWith("`n")) {
        $normalized += "`n"
    }
    $name = [System.IO.Path]::GetFileName($path)
    if (Test-Path -LiteralPath $path) {
        $current = [System.IO.File]::ReadAllText($path)
        if ($current -ceq $normalized) {
            if (-not $Check) {
                Write-Output "unchanged $name"
            }
            return
        }
    }
    $staleFiles.Add($name)
    if (-not $Check) {
        [System.IO.File]::WriteAllText($path, $normalized, [System.Text.UTF8Encoding]::new($false))
        Write-Output "updated $name"
    }
}

Save-GeneratedFile $docsPath $markdownText
Save-GeneratedFile $svgPath $svgText
Save-GeneratedFile $htmlPath $htmlText

if ($Check -and $staleFiles.Count -gt 0) {
    throw ('keybind map is out of date: ' + ($staleFiles -join ', ') + ' (run scripts/generate-keybind-map.ps1)')
}
