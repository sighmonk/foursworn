[CmdletBinding()]
param(
    [string]$InstancePath = '',
    [string]$LogPath = '',
    [string]$WaitFor = '',
    [switch]$IncludeExisting,
    [switch]$Chat,
    [switch]$Spark,
    [switch]$Summary,
    [switch]$Crash,
    [string]$Since = '',
    [string]$Until = '',
    [int]$TimeoutSeconds = 0
)

# Log tools for an agent driving the game: wait for a line, read chat output, list
# spark profile links, group WARN/ERROR/FATAL lines (known noise separated from
# actionable groups using scripts/client-log-patterns.json), and show crash reports.
# See docs/tooling.md#agent-logps1.
#
#   .\scripts\agent-log.ps1 -Wait "joined the game" -TimeoutSeconds 60
#   .\scripts\agent-log.ps1 -Chat -Since "\[CHAT\] /spark" -Until "Stopping!"
#   .\scripts\agent-log.ps1 -Spark
#   .\scripts\agent-log.ps1 -Summary
#   .\scripts\agent-log.ps1 -Summary -Since "Preparing spawn area" -Until "Stopping!"
#   .\scripts\agent-log.ps1 -Crash
#
# The instance is -InstancePath, else the marked Foursworn Agent instance, else the
# one packwiz instance; -LogPath reads one file and takes the instance from a
# <minecraft>\logs\ path when -InstancePath is not given.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$patternsPath = Join-Path $PSScriptRoot 'client-log-patterns.json'
$markerName = '.foursworn-agent'

function Read-LogText {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return '' }
    $stream = $null
    try {
        $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $reader = New-Object IO.StreamReader($stream, [Text.Encoding]::UTF8)
        try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
    } catch {
        return ''
    } finally {
        if ($stream) { $stream.Dispose() }
    }
}

function Find-MatchLine {
    param(
        [Parameter(Mandatory)][AllowEmptyString()][string]$Text,
        [Parameter(Mandatory)][int]$Baseline,
        [Parameter(Mandatory)][string]$Pattern
    )
    if ($Text.Length -le $Baseline) { return $null }
    $match = [regex]::Match($Text.Substring($Baseline), $Pattern)
    if (-not $match.Success) { return $null }
    $index = $Baseline + $match.Index
    $lineStart = $Text.LastIndexOf("`n", [Math]::Max(0, $index - 1)) + 1
    $lineEnd = $Text.IndexOf("`n", $index)
    if ($lineEnd -lt 0) { $lineEnd = $Text.Length }
    $line = $Text.Substring($lineStart, $lineEnd - $lineStart).TrimEnd("`r")
    $lineNumber = ([regex]::Matches($Text.Substring(0, $lineStart), "`n")).Count + 1
    return [pscustomobject]@{ Line = $line; LineNumber = $lineNumber }
}

function Resolve-DefaultInstance {
    $instancesRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
    $agent = Join-Path $instancesRoot 'Foursworn Agent'
    if (Test-Path -LiteralPath (Join-Path $agent $markerName)) { return $agent }
    $candidates = @(Get-ChildItem -LiteralPath $instancesRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'minecraft\packwiz.json') })
    if ($candidates.Count -eq 1) { return $candidates[0].FullName }
    throw "cannot pick the instance (found $($candidates.Count) packwiz instances); pass -InstancePath or -LogPath"
}

function Invoke-Wait {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Pattern, [Parameter(Mandatory)][int]$Timeout, [switch]$Existing)
    $baseline = 0
    if (-not $Existing) { $baseline = (Read-LogText -Path $Path).Length }
    $deadline = (Get-Date).AddSeconds($Timeout)
    while ($true) {
        $text = Read-LogText -Path $Path
        if ($text.Length -lt $baseline) { $baseline = 0 }
        $hit = Find-MatchLine -Text $text -Baseline $baseline -Pattern $Pattern
        if ($hit) {
            Write-Output "matched /$Pattern/ at line $($hit.LineNumber): $($hit.Line)"
            return
        }
        if ((Get-Date) -ge $deadline) {
            Write-Output "timed out after $Timeout s waiting for /$Pattern/ in $Path"
            exit 1
        }
        Start-Sleep -Milliseconds 300
    }
}

function Get-LogWindow {
    param([string[]]$Lines, [string]$SincePattern, [string]$UntilPattern)

    $total = $Lines.Count
    $start = 0
    if ($SincePattern) {
        $found = -1
        for ($i = 0; $i -lt $total; $i++) {
            if ($Lines[$i] -match $SincePattern) { $found = $i; break }
        }
        if ($found -lt 0) {
            return [pscustomobject]@{ Ok = $false; Missing = $SincePattern; Total = $total; Entries = @(); SinceNumber = 0; UntilNumber = 0 }
        }
        $start = $found
    }

    $end = $total - 1
    $untilFound = $false
    if ($UntilPattern) {
        for ($i = $start; $i -lt $total; $i++) {
            if ($Lines[$i] -match $UntilPattern) { $end = $i; $untilFound = $true; break }
        }
    }

    $entries = New-Object System.Collections.ArrayList
    for ($i = $start; $i -le $end; $i++) {
        [void]$entries.Add([pscustomobject]@{ Number = $i + 1; Text = $Lines[$i] })
    }
    return [pscustomobject]@{
        Ok          = $true
        Missing     = ''
        Total       = $total
        Entries     = @($entries)
        SinceNumber = $start + 1
        UntilNumber = if ($UntilPattern -and $untilFound) { $end + 1 } else { 0 }
    }
}

function Write-WindowFailure {
    param([Parameter(Mandatory)]$Window, [Parameter(Mandatory)][string]$Path)
    Write-Output "marker not found for -Since /$($Window.Missing)/ in $Path ($($Window.Total) lines)"
    exit 1
}

function Invoke-Chat {
    param([Parameter(Mandatory)][string]$Path)

    $lines = @(Get-Content -LiteralPath $Path)
    $window = Get-LogWindow -Lines $lines -SincePattern $Since -UntilPattern $Until
    if (-not $window.Ok) { Write-WindowFailure -Window $window -Path $Path }

    $count = 0
    foreach ($entry in $window.Entries) {
        # only the chat component logger: mixin debug lines can contain "[CHAT]" too
        if ($entry.Text -match '\[net\.minecraft\.client\.gui\.components\.ChatComponent/\]: \[CHAT\] ') {
            Write-Output $entry.Text
            $count++
        }
    }
    if ($count -eq 0) {
        if ($window.Entries.Count -eq 0) {
            Write-Output "no [CHAT] lines in $Path (the log is empty)"
        } else {
            $lastNumber = $window.Entries[$window.Entries.Count - 1].Number
            Write-Output "no [CHAT] lines in $Path (lines $($window.SinceNumber)-$lastNumber)"
        }
    }
}

function Invoke-Spark {
    param([Parameter(Mandatory)][string]$Path, [string]$GameDir)

    $links = [ordered]@{}

    $sources = @()
    if ($GameDir) {
        $activityPath = Join-Path $GameDir 'config\spark\activity.json'
        if (Test-Path -LiteralPath $activityPath) {
            $sources += $activityPath
            try {
                $activity = @(Get-Content -LiteralPath $activityPath -Raw | ConvertFrom-Json)
                foreach ($entry in $activity) {
                    $data = $entry.data
                    if ($null -eq $data) { continue }
                    if ($data.type -ne 'url' -or -not $data.value) { continue }
                    $value = [string]$data.value
                    if ($value -notmatch '^https?://') { continue }
                    $time = $null
                    if ($entry.time) { $time = [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$entry.time).LocalDateTime }
                    Add-SparkLink -Table $links -Url $value -Time $time -Source 'activity'
                }
            } catch {
                Write-Output "warning: cannot read $activityPath : $($_.Exception.Message)"
            }
        }
    } else {
        $sources += '(no instance, activity.json not checked)'
    }
    $sources += $Path

    $text = Read-LogText -Path $Path
    if ($text) {
        foreach ($match in [regex]::Matches($text, 'https://spark\.lucko\.me/(?!docs/)[A-Za-z0-9]+')) {
            $lineStart = $text.LastIndexOf("`n", $match.Index) + 1
            $lineEnd = $text.IndexOf("`n", $match.Index)
            if ($lineEnd -lt 0) { $lineEnd = $text.Length }
            $line = $text.Substring($lineStart, $lineEnd - $lineStart)
            $time = $null
            $stamp = [regex]::Match($line, '^\[(\d{2}[A-Za-z]{3}\d{4} \d{2}:\d{2}:\d{2}\.\d{3})\]')
            if ($stamp.Success) {
                try {
                    $time = [datetime]::ParseExact($stamp.Groups[1].Value, 'ddMMMyyyy HH:mm:ss.fff', [Globalization.CultureInfo]::InvariantCulture)
                } catch {
                    $time = $null
                }
            }
            Add-SparkLink -Table $links -Url $match.Value -Time $time -Source 'log'
        }
    }

    $sorted = @($links.Values | Sort-Object -Property @{ Expression = 'Time'; Descending = $true }, Url)
    if ($sorted.Count -eq 0) {
        Write-Output "no spark links in $($sources -join ' or ')"
        return
    }
    foreach ($item in $sorted) {
        $when = '????-??-?? ??:??:??'
        if ($item.Time) { $when = $item.Time.ToString('yyyy-MM-dd HH:mm:ss') }
        Write-Output ("{0}  {1}  ({2})" -f $when, $item.Url, ($item.Sources -join ', '))
    }
}

function Add-SparkLink {
    param([Parameter(Mandatory)]$Table, [Parameter(Mandatory)][string]$Url, $Time, [Parameter(Mandatory)][string]$Source)
    if (-not $Table.Contains($Url)) {
        $Table[$Url] = [pscustomobject]@{
            Url     = $Url
            Time    = $Time
            Sources = New-Object System.Collections.ArrayList
        }
    }
    $item = $Table[$Url]
    if ($Time -and (-not $item.Time -or $Time -gt $item.Time)) { $item.Time = $Time }
    if (-not $item.Sources.Contains($Source)) { [void]$item.Sources.Add($Source) }
}

function Get-CrashReports {
    param([string]$GameDir)
    if (-not $GameDir) { return [pscustomobject]@{ Known = $false; Reports = @(); Dir = '' } }
    $dir = Join-Path $GameDir 'crash-reports'
    $reports = @()
    if (Test-Path -LiteralPath $dir) {
        $reports = @(Get-ChildItem -LiteralPath $dir -File -Filter '*.txt' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending)
    }
    return [pscustomobject]@{ Known = $true; Reports = $reports; Dir = $dir }
}

function Get-FirstExceptionLine {
    param([Parameter(Mandatory)][string]$ReportPath)
    $lines = @(Get-Content -LiteralPath $ReportPath -TotalCount 60 -ErrorAction SilentlyContinue)
    foreach ($line in $lines) {
        if ($line -match '^[A-Za-z_$][\w.$]*(Exception|Error)\b') { return $line.Trim() }
    }
    return ''
}

function Invoke-Crash {
    param([string]$GameDir)

    $info = Get-CrashReports -GameDir $GameDir
    if (-not $info.Known) {
        Write-Output 'no crash reports: pass -InstancePath or a <minecraft>\logs\ -LogPath to locate them'
        return
    }
    if ($info.Reports.Count -eq 0) {
        Write-Output "no crash reports in $($info.Dir)"
        return
    }
    foreach ($report in $info.Reports) {
        Write-Output $report.FullName
        Write-Output "  written: $($report.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))"
        $description = ''
        $time = ''
        foreach ($line in @(Get-Content -LiteralPath $report.FullName -TotalCount 40 -ErrorAction SilentlyContinue)) {
            if ($line -match '^Description:\s*(.*)$') { $description = $Matches[1].Trim() }
            elseif ($line -match '^Time:\s*(.*)$') { $time = $Matches[1].Trim() }
        }
        $exception = Get-FirstExceptionLine -ReportPath $report.FullName
        if ($description) { Write-Output "  description: $description" }
        if ($time) { Write-Output "  time: $time" }
        if ($exception) { Write-Output "  exception: $exception" }
    }
}

function Invoke-Summary {
    param([Parameter(Mandatory)][string]$Path, [string]$GameDir)

    if (-not (Test-Path -LiteralPath $patternsPath)) { throw "pattern list not found: $patternsPath" }
    $config = Get-Content -LiteralPath $patternsPath -Raw | ConvertFrom-Json
    $patterns = @($config.patterns)

    $lines = @(Get-Content -LiteralPath $Path)
    $window = Get-LogWindow -Lines $lines -SincePattern $Since -UntilPattern $Until
    if (-not $window.Ok) { Write-WindowFailure -Window $window -Path $Path }

    $actionable = [ordered]@{}
    $noise = [ordered]@{}
    $failures = [ordered]@{}
    $severity = @{ WARN = 0; ERROR = 0; FATAL = 0 }
    $noiseLines = 0
    $failureLines = 0
    $actionLines = 0

    foreach ($entry in $window.Entries) {
        $parsed = [regex]::Match($entry.Text, '^\[(?<time>[^\]]+)\] \[(?<thread>[^\]]*)/(?<level>TRACE|DEBUG|INFO|WARN|ERROR|FATAL)\] \[(?<logger>[^\]]+)\]: (?<msg>.*)$')
        if (-not $parsed.Success) { continue }
        $level = $parsed.Groups['level'].Value
        if ($level -ne 'WARN' -and $level -ne 'ERROR' -and $level -ne 'FATAL') { continue }
        $severity[$level]++
        $logger = $parsed.Groups['logger'].Value.TrimEnd('/')
        $message = $parsed.Groups['msg'].Value

        $pattern = $null
        foreach ($candidate in $patterns) {
            if ([regex]::IsMatch($entry.Text, $candidate.regex)) { $pattern = $candidate; break }
        }
        if ($pattern) {
            $name = $pattern.name
            if ($pattern.PSObject.Properties['ignore'] -and [bool]$pattern.ignore) {
                $noiseLines++
                if (-not $noise.Contains($name)) {
                    $noise[$name] = [pscustomobject]@{ Name = $name; Count = 0; Doc = $pattern.doc; Example = $entry.Text.Trim(); Line = $entry.Number }
                }
                $noise[$name].Count++
            } else {
                $failureLines++
                if (-not $failures.Contains($name)) {
                    $failures[$name] = [pscustomobject]@{ Name = $name; Count = 0; Doc = $pattern.doc; Example = $entry.Text.Trim(); Line = $entry.Number }
                }
                $failures[$name].Count++
            }
            continue
        }

        $actionLines++
        $signature = ($message -replace '\u00a7.', '' -replace '\d+', '#')
        if ($signature.Length -gt 140) { $signature = $signature.Substring(0, 140) }
        $key = "$level|$logger|$signature"
        if (-not $actionable.Contains($key)) {
            $actionable[$key] = [pscustomobject]@{
                Level   = $level
                Logger  = $logger
                Count   = 0
                Example = $message.Trim()
                Line    = $entry.Number
            }
        }
        $actionable[$key].Count++
    }

    $totalSeverity = $severity['WARN'] + $severity['ERROR'] + $severity['FATAL']
    Write-Output "log: $Path ($($window.Total) lines)"
    if ($Since -or $Until) {
        $lastNumber = 0
        if ($window.Entries.Count -gt 0) { $lastNumber = $window.Entries[$window.Entries.Count - 1].Number }
        Write-Output "window: lines $($window.SinceNumber)-$lastNumber"
    }
    Write-Output "severity: $($severity['WARN']) WARN, $($severity['ERROR']) ERROR, $($severity['FATAL']) FATAL ($totalSeverity total)"

    Write-Output "known failure patterns: $failureLines line(s) in $($failures.Count) pattern(s)"
    foreach ($item in @($failures.Values | Sort-Object -Property @{ Expression = 'Count'; Descending = $true }, Name)) {
        Write-Output "  FAIL $($item.Count) x [$($item.Name)] $($item.Example) (first line $($item.Line), see $($item.Doc))"
    }

    Write-Output "actionable: $actionLines line(s) in $($actionable.Count) group(s)"
    $shown = 0
    foreach ($item in @($actionable.Values | Sort-Object -Property @{ Expression = 'Count'; Descending = $true }, Level, Logger)) {
        if ($shown -ge 15) { break }
        Write-Output "  $($item.Count) x $($item.Level) [$($item.Logger)] $($item.Example) (first line $($item.Line))"
        $shown++
    }
    if ($actionable.Count -gt $shown) { Write-Output "  ... $($actionable.Count - $shown) more group(s)" }

    Write-Output "noise: $noiseLines line(s) in $($noise.Count) pattern(s)"
    foreach ($item in @($noise.Values | Sort-Object -Property @{ Expression = 'Count'; Descending = $true }, Name)) {
        Write-Output "  $($item.Count) x $($item.Name) (see $($item.Doc))"
    }

    $crashes = Get-CrashReports -GameDir $GameDir
    if (-not $crashes.Known) {
        Write-Output 'crash reports: unknown (no instance resolved)'
    } elseif ($crashes.Reports.Count -eq 0) {
        Write-Output 'crash reports: none'
    } else {
        $newest = $crashes.Reports[0]
        Write-Output "crash reports: $($crashes.Reports.Count), newest $($newest.Name) ($($newest.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
    }

    if ($GameDir) {
        $faults = Join-Path $GameDir 'config\chunksmith\worldgen-faults.txt'
        if (Test-Path -LiteralPath $faults) {
            $faultInfo = Get-Item -LiteralPath $faults
            Write-Output "worldgen faults: $faults ($($faultInfo.Length) bytes, written $($faultInfo.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
            $preview = @(Get-Content -LiteralPath $faults -TotalCount 3 -ErrorAction SilentlyContinue | Where-Object { $_.Trim() })
            foreach ($line in $preview) { Write-Output "  $($line.Trim())" }
        } else {
            Write-Output 'worldgen faults: none'
        }
    } else {
        Write-Output 'worldgen faults: unknown (no instance resolved)'
    }
}

if ($TimeoutSeconds -lt 0) { throw '-TimeoutSeconds must be 0 or more.' }

$modes = @()
if ($WaitFor) { $modes += 'wait' }
if ($Chat) { $modes += 'chat' }
if ($Spark) { $modes += 'spark' }
if ($Summary) { $modes += 'summary' }
if ($Crash) { $modes += 'crash' }
if ($modes.Count -eq 0) { throw 'choose a mode: -Wait <regex>, -Chat, -Spark, -Summary or -Crash.' }
if ($modes.Count -gt 1) { throw "choose one mode, got: $($modes -join ', ')." }
$mode = $modes[0]

if ($IncludeExisting -and $mode -ne 'wait') { throw '-IncludeExisting only applies to -Wait.' }
if ($TimeoutSeconds -gt 0 -and $mode -ne 'wait') { throw '-TimeoutSeconds only applies to -Wait.' }
if (($Since -or $Until) -and $mode -notin @('chat', 'summary')) { throw '-Since and -Until apply to -Chat and -Summary only.' }
if ($Since) {
    try { $null = [regex]::new($Since) } catch { throw "invalid -Since regex: $($_.Exception.Message)" }
}
if ($Until) {
    try { $null = [regex]::new($Until) } catch { throw "invalid -Until regex: $($_.Exception.Message)" }
}
if ($WaitFor) {
    try { $null = [regex]::new($WaitFor) } catch { throw "invalid -WaitFor regex: $($_.Exception.Message)" }
}

$gameDir = $null
if ($InstancePath) {
    $instance = [IO.Path]::GetFullPath($InstancePath).TrimEnd('\', '/')
    $gameDir = Join-Path $instance 'minecraft'
    if (-not (Test-Path -LiteralPath $gameDir)) {
        throw "Not a Prism instance folder (no minecraft subfolder): $instance"
    }
} elseif ($LogPath) {
    $resolvedLog = [IO.Path]::GetFullPath($LogPath)
    $parent = Split-Path -Parent $resolvedLog
    if ((Split-Path -Leaf $parent) -ieq 'logs') { $gameDir = Split-Path -Parent $parent }
    $LogPath = $resolvedLog
} else {
    $gameDir = Join-Path (Resolve-DefaultInstance) 'minecraft'
}
if (-not $LogPath) { $LogPath = Join-Path $gameDir 'logs\latest.log' }
if ($mode -ne 'wait' -and -not (Test-Path -LiteralPath $LogPath)) {
    throw "log file not found: $LogPath (launch the instance first or pass -LogPath)"
}

if ($mode -eq 'wait') {
    $timeout = 120
    if ($TimeoutSeconds -gt 0) { $timeout = $TimeoutSeconds }
    Invoke-Wait -Path $LogPath -Pattern $WaitFor -Timeout $timeout -Existing:$IncludeExisting
} elseif ($mode -eq 'chat') {
    Invoke-Chat -Path $LogPath
} elseif ($mode -eq 'spark') {
    Invoke-Spark -Path $LogPath -GameDir $gameDir
} elseif ($mode -eq 'summary') {
    Invoke-Summary -Path $LogPath -GameDir $gameDir
} elseif ($mode -eq 'crash') {
    Invoke-Crash -GameDir $gameDir
}
