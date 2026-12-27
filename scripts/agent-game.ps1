[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('provision', 'launch', 'join-server', 'stop', 'status')]
    [string]$Action,

    [string]$InstancePath = '',
    [string]$DonorInstancePath = '',
    [string]$PrismPath = '',
    [string]$Profile = '',
    [string]$Offline = '',
    [string]$World = '',
    [string]$Server = '',
    [string]$WaitFor = '',
    [int]$TimeoutSeconds = 0,
    [switch]$SkipSync,
    [switch]$DryRun
)

# Lifecycle of the dedicated Prism instance an agent may drive. The instance root
# carries a .foursworn-agent marker; only a marked instance is launched, waited on,
# stopped or provisioned over. The player's instance has no marker and is never
# touched, and a Prism launcher the user already has open is never closed.
#
#   .\scripts\agent-game.ps1 -Action provision -DryRun
#   .\scripts\agent-game.ps1 -Action provision
#   .\scripts\agent-game.ps1 -Action launch -WaitFor "Sound engine started"
#   .\scripts\agent-game.ps1 -Action launch -World "Agent-flat" -Offline Agent
#   .\scripts\agent-game.ps1 -Action join-server -Server 127.0.0.1:25565
#   .\scripts\agent-game.ps1 -Action status
#   .\scripts\agent-game.ps1 -Action stop
#
# Instance path: -InstancePath, else FOURSWORN_AGENT_INSTANCE, else
# %APPDATA%\PrismLauncher\instances\Foursworn Agent. Prism path: -PrismPath, else
# FOURSWORN_PRISM, else the running launcher or a standard install location.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$agentWorkspace = Join-Path $root '.agent'
$statePath = Join-Path $agentWorkspace 'game-state.json'
$markerName = '.foursworn-agent'
$defaultInstanceName = 'Foursworn Agent'

$instanceDir = $null
$timeout = 0

function Stop-WithError {
    param([Parameter(Mandatory)][string]$Message)
    Write-Output $Message
    exit 1
}

function Resolve-AgentInstancePath {
    if ($InstancePath) { return [IO.Path]::GetFullPath($InstancePath).TrimEnd('\', '/') }
    if ($env:FOURSWORN_AGENT_INSTANCE) { return [IO.Path]::GetFullPath($env:FOURSWORN_AGENT_INSTANCE).TrimEnd('\', '/') }
    return (Join-Path $env:APPDATA "PrismLauncher\instances\$defaultInstanceName")
}

function Assert-AgentInstance {
    param([Parameter(Mandatory)][string]$Path)
    $marker = Join-Path $Path $markerName
    if (Test-Path -LiteralPath $marker) { return }
    if (Test-Path -LiteralPath (Join-Path $Path 'instance.cfg')) {
        throw "refusing to touch '$Path': it is not an agent instance (missing $markerName). Run -Action provision for the agent instance, or leave the player's instance alone."
    }
    throw "agent instance not provisioned: $Path (no $markerName marker). Run -Action provision first."
}

function Resolve-DonorInstance {
    param([string]$Explicit, [Parameter(Mandatory)][string]$AgentPath)

    if ($Explicit) {
        $path = [IO.Path]::GetFullPath($Explicit)
        if (-not (Test-Path -LiteralPath (Join-Path $path 'instance.cfg'))) {
            throw "donor is not a Prism instance (no instance.cfg): $path"
        }
        return $path
    }

    $instancesRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
    $candidates = @(Get-ChildItem -LiteralPath $instancesRoot -Directory -ErrorAction SilentlyContinue | Where-Object {
        if ($_.FullName.TrimEnd('\') -ieq $AgentPath.TrimEnd('\')) { return $false }
        if (Test-Path -LiteralPath (Join-Path $_.FullName $markerName)) { return $false }
        (Test-Path -LiteralPath (Join-Path $_.FullName 'instance.cfg')) -and
        (Test-Path -LiteralPath (Join-Path $_.FullName 'minecraft\packwiz.json'))
    })
    if ($candidates.Count -eq 1) { return $candidates[0].FullName }
    if ($candidates.Count -eq 0) {
        throw "no donor Prism instance found (a packwiz-synced instance other than the agent one); pass -DonorInstancePath"
    }
    $names = ($candidates | ForEach-Object { $_.Name }) -join ', '
    throw "several packwiz instances could be the donor ($names); pass -DonorInstancePath"
}

function Resolve-PrismLauncher {
    $candidates = New-Object System.Collections.ArrayList
    if ($PrismPath) {
        [void]$candidates.Add($PrismPath)
    } elseif ($env:FOURSWORN_PRISM) {
        [void]$candidates.Add($env:FOURSWORN_PRISM)
    } else {
        foreach ($proc in @(Get-Process -Name 'prismlauncher' -ErrorAction SilentlyContinue)) {
            if ($proc.Path) { [void]$candidates.Add($proc.Path) }
        }
        [void]$candidates.Add('C:\PrismLauncher\prismlauncher.exe')
        if ($env:LOCALAPPDATA) {
            [void]$candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\PrismLauncher\prismlauncher.exe'))
            [void]$candidates.Add((Join-Path $env:LOCALAPPDATA 'PrismLauncher\prismlauncher.exe'))
        }
        if ($env:ProgramFiles) { [void]$candidates.Add((Join-Path $env:ProgramFiles 'PrismLauncher\prismlauncher.exe')) }
        if (${env:ProgramFiles(x86)}) { [void]$candidates.Add((Join-Path ${env:ProgramFiles(x86)} 'PrismLauncher\prismlauncher.exe')) }
    }

    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    $tried = ($candidates | Where-Object { $_ }) -join '; '
    throw "Prism Launcher not found (tried: $tried); pass -PrismPath or set FOURSWORN_PRISM"
}

function Get-GameProcesses {
    param([Parameter(Mandatory)][string]$InstanceDir)
    # Prism 12 starts the game through NewLaunch: no --gameDir on the command line, but
    # -Djava.library.path and the classpath carry <instance>\natives and <instance>\minecraft.
    # The trailing separator keeps an instance id from matching a longer sibling name.
    $needle = $InstanceDir.TrimEnd('\', '/').Replace('/', '\') + '\'
    foreach ($proc in @(Get-CimInstance Win32_Process -Filter "Name = 'javaw.exe' OR Name = 'java.exe'" -ErrorAction SilentlyContinue)) {
        if (-not $proc.CommandLine) { continue }
        if ($proc.CommandLine.Replace('/', '\').IndexOf($needle, [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
        [pscustomobject]@{ Id = [int]$proc.ProcessId; Started = $proc.CreationDate }
    }
}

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

function Wait-GameLog {
    param(
        [Parameter(Mandatory)][string]$LogPath,
        [Parameter(Mandatory)][string]$Pattern,
        [Parameter(Mandatory)][int]$BaselineLength,
        [Parameter(Mandatory)][int]$Timeout,
        [Parameter(Mandatory)][int]$ProcessId
    )

    $deadline = (Get-Date).AddSeconds($Timeout)
    $baseline = $BaselineLength
    while ($true) {
        $text = Read-LogText -Path $LogPath
        if ($text.Length -lt $baseline) { $baseline = 0 }
        $hit = Find-MatchLine -Text $text -Baseline $baseline -Pattern $Pattern
        if ($hit) {
            return [pscustomobject]@{ Status = 'matched'; Line = $hit.Line; LineNumber = $hit.LineNumber; Text = $text; Baseline = $baseline }
        }
        if (-not (Get-Process -Id $ProcessId -ErrorAction SilentlyContinue)) {
            # the process may have written its last lines just before exiting
            Start-Sleep -Milliseconds 200
            $text = Read-LogText -Path $LogPath
            if ($text.Length -lt $baseline) { $baseline = 0 }
            $hit = Find-MatchLine -Text $text -Baseline $baseline -Pattern $Pattern
            if ($hit) {
                return [pscustomobject]@{ Status = 'matched'; Line = $hit.Line; LineNumber = $hit.LineNumber; Text = $text; Baseline = $baseline }
            }
            return [pscustomobject]@{ Status = 'exited'; Text = $text; Baseline = $baseline }
        }
        if ((Get-Date) -ge $deadline) {
            return [pscustomobject]@{ Status = 'timeout'; Text = $text; Baseline = $baseline }
        }
        Start-Sleep -Milliseconds 300
    }
}

function Get-RecentErrors {
    param([AllowEmptyString()][string]$Text, [int]$Baseline)
    if ($Text.Length -le $Baseline) { return @() }
    return @($Text.Substring($Baseline) -split "`n" |
        Where-Object { $_ -match '/(ERROR|FATAL)\]' } |
        Select-Object -Last 5 |
        ForEach-Object { $_.TrimEnd("`r") })
}

function Save-State {
    param([Parameter(Mandatory)]$State)
    if (-not (Test-Path -LiteralPath $agentWorkspace)) {
        New-Item -ItemType Directory -Force -Path $agentWorkspace | Out-Null
    }
    $json = $State | ConvertTo-Json -Depth 4
    [IO.File]::WriteAllText($statePath, $json + "`n", [Text.UTF8Encoding]::new($false))
}

function Read-State {
    if (-not (Test-Path -LiteralPath $statePath)) { return $null }
    try { return (Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json) } catch { return $null }
}

function Get-StateValue {
    param($State, [string]$Name)
    if ($null -eq $State) { return $null }
    $property = $State.PSObject.Properties[$Name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Write-AgentInstanceCfg {
    param(
        [Parameter(Mandatory)][string]$DonorDir,
        [Parameter(Mandatory)][string]$TargetCfg,
        [Parameter(Mandatory)][string]$InstanceName
    )
    $donorCfg = Join-Path $DonorDir 'instance.cfg'
    if (-not (Test-Path -LiteralPath $donorCfg)) { throw "donor has no instance.cfg: $DonorDir" }
    $text = Get-Content -LiteralPath $donorCfg -Raw
    $overrides = @{
        name                   = $InstanceName
        uuid                   = [Guid]::NewGuid().ToString('N')
        ManagedPack            = 'false'
        ManagedPackID          = ''
        ManagedPackType        = ''
        ManagedPackName        = ''
        ManagedPackVersionID   = ''
        ManagedPackVersionName = ''
        ManagedPackURL         = ''
        JoinServerOnLaunch     = 'false'
        lastLaunchTime         = ''
        lastTimePlayed         = '0'
        totalTimePlayed        = '0'
        notes                  = ''
    }
    foreach ($key in $overrides.Keys) {
        $pattern = '(?m)^' + [regex]::Escape($key) + '=[^\r\n]*'
        if ([regex]::IsMatch($text, $pattern)) {
            $value = $overrides[$key].Replace('$', '$$')
            $text = [regex]::Replace($text, $pattern, "$key=$value")
        }
    }
    [IO.File]::WriteAllText($TargetCfg, $text, [Text.UTF8Encoding]::new($false))
}

function Get-AgentMarkerText {
    return "foursworn agent instance`nscripts/agent-game.ps1 may launch, stop and overwrite files in this instance; the player's instance has no such marker.`n"
}

function Invoke-Provision {
    param([Parameter(Mandatory)][string]$Path, [string]$Donor)

    $instanceId = Split-Path -Leaf $Path
    $markerPath = Join-Path $Path $markerName
    $cfgPath = Join-Path $Path 'instance.cfg'
    $packPath = Join-Path $Path 'mmc-pack.json'
    $dir = Join-Path $Path 'minecraft'

    if ((Test-Path -LiteralPath $cfgPath) -and -not (Test-Path -LiteralPath $markerPath)) {
        throw "refusing to provision over an existing Prism instance that is not an agent instance: $Path"
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        if ($DryRun) {
            Write-Output "dry run, would create $Path (staged folder moved into place: mmc-pack.json and instance.cfg from the donor, minecraft\, $markerName)"
        } else {
            # Stage next to the target so the move is a rename. An open Prism launcher
            # rescans the instances folder on that rename and loads the instance with its
            # instance.cfg already in place; a folder built item by item is scanned while
            # still empty and stays unknown until the launcher restarts.
            $parent = Split-Path -Parent $Path
            $donorDir = Resolve-DonorInstance -Explicit $Donor -AgentPath $Path
            if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
            $staging = Join-Path $parent ('.' + $instanceId + '.provisioning-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
            try {
                New-Item -ItemType Directory -Force -Path $staging | Out-Null
                Copy-Item -LiteralPath (Join-Path $donorDir 'mmc-pack.json') -Destination (Join-Path $staging 'mmc-pack.json')
                Write-AgentInstanceCfg -DonorDir $donorDir -TargetCfg (Join-Path $staging 'instance.cfg') -InstanceName $instanceId
                New-Item -ItemType Directory -Force -Path (Join-Path $staging 'minecraft') | Out-Null
                [IO.File]::WriteAllText((Join-Path $staging $markerName), (Get-AgentMarkerText), [Text.UTF8Encoding]::new($false))
                Move-Item -LiteralPath $staging -Destination $Path
            } finally {
                if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue }
            }
            Write-Output "+ created $Path"
            Write-Output "+ created $packPath from $donorDir"
            Write-Output "+ created $cfgPath"
            Write-Output "+ created $dir"
            Write-Output "+ created $markerPath"
        }
    } else {
        Write-Output "= unchanged $Path"
        if (Test-Path -LiteralPath $packPath) {
            Write-Output "= unchanged $packPath"
        } elseif ($DryRun) {
            Write-Output "dry run, would copy mmc-pack.json from the donor instance"
        } else {
            $donorDir = Resolve-DonorInstance -Explicit $Donor -AgentPath $Path
            Copy-Item -LiteralPath (Join-Path $donorDir 'mmc-pack.json') -Destination $packPath
            Write-Output "+ created $packPath from $donorDir"
        }
        if (Test-Path -LiteralPath $cfgPath) {
            Write-Output "= unchanged $cfgPath"
        } elseif ($DryRun) {
            Write-Output "dry run, would write $cfgPath (name '$instanceId', new uuid, ManagedPack=false)"
        } else {
            $donorDir = Resolve-DonorInstance -Explicit $Donor -AgentPath $Path
            Write-AgentInstanceCfg -DonorDir $donorDir -TargetCfg $cfgPath -InstanceName $instanceId
            Write-Output "+ created $cfgPath"
        }
        if (Test-Path -LiteralPath $dir) {
            Write-Output "= unchanged $dir"
        } elseif ($DryRun) {
            Write-Output "dry run, would create $dir"
        } else {
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Write-Output "+ created $dir"
        }
        if (Test-Path -LiteralPath $markerPath) {
            Write-Output "= unchanged $markerPath"
        } elseif ($DryRun) {
            Write-Output "dry run, would write $markerPath"
        } else {
            [IO.File]::WriteAllText($markerPath, (Get-AgentMarkerText), [Text.UTF8Encoding]::new($false))
            Write-Output "+ created $markerPath"
        }
    }

    if ($SkipSync) {
        Write-Output 'skip sync (-SkipSync)'
    } elseif ($DryRun) {
        Write-Output "dry run, would run: $(Join-Path $PSScriptRoot 'sync-instance.ps1') -InstancePath `"$Path`""
    } else {
        Write-Output "syncing the pack into $Path"
        & (Join-Path $PSScriptRoot 'sync-instance.ps1') -InstancePath $Path
    }
}

function Test-RunningLauncherKnows {
    param([Parameter(Mandatory)][string]$InstanceId)
    $logsDir = Join-Path $env:APPDATA 'PrismLauncher\logs'
    $logs = @(Get-ChildItem -LiteralPath $logsDir -File -Filter 'PrismLauncher-*.log' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1)
    if ($logs.Count -eq 0) { return $true }
    $text = Read-LogText -Path $logs[0].FullName
    if (-not $text) { return $true }
    return ($text.IndexOf('Found instance ID "' + $InstanceId + '"') -ge 0)
}

function Set-QuickPlayConfig {
    param([Parameter(Mandatory)][string]$MinecraftDir, [switch]$DryRun)

    # Prism quick play (-w) opens the world before NeoForge reaches
    # CommonModLoader.finish, where InterModEnqueue runs; irons_spells_js registers
    # Iron's Spellbooks' server config in that event, so the integrated server
    # would crash on world start. Remove Reloading Screen's default
    # hideOverlays = "ALL" closes the loading overlay early (the title screen shows
    # before mod loading ends), which is what lets quick play start the world at
    # that point; RELOADING shows the initial loading screen and still hides
    # in-game reloads. See #545.
    $path = Join-Path $MinecraftDir 'config\rrls.toml'
    $text = ''
    if (Test-Path -LiteralPath $path) { $text = [IO.File]::ReadAllText($path) }
    if ($text -match '(?m)^\s*hideOverlays\s*=\s*"RELOADING"\s*$') {
        Write-Output "= unchanged $path (hideOverlays = RELOADING)"
        return
    }
    if ($DryRun) {
        if (Test-Path -LiteralPath $path) {
            Write-Output "dry run, would set hideOverlays = RELOADING in $path"
        } else {
            Write-Output "dry run, would create $path with hideOverlays = RELOADING"
        }
        return
    }
    $line = 'hideOverlays = "RELOADING"'
    if (Test-Path -LiteralPath $path) {
        if ($text -match '(?m)^\s*hideOverlays\s*=') {
            $text = [regex]::Replace($text, '(?m)^\s*hideOverlays\s*=\s*"[^"]*"', $line)
        } else {
            if ($text.Length -gt 0 -and -not $text.EndsWith("`n")) { $text += "`n" }
            $text += $line + "`n"
        }
    } else {
        $configDir = Split-Path -Parent $path
        if (-not (Test-Path -LiteralPath $configDir)) { New-Item -ItemType Directory -Force -Path $configDir | Out-Null }
        $text = $line + "`n"
    }
    [IO.File]::WriteAllText($path, $text, [Text.UTF8Encoding]::new($false))
    Write-Output "+ set hideOverlays = RELOADING in $path (the initial loading screen is shown so the quick play world starts after mod loading)"
}

function Invoke-Launch {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Mode, [Parameter(Mandatory)][int]$Timeout)

    $instanceId = Split-Path -Leaf $Path
    $dir = Join-Path $Path 'minecraft'
    $logPath = Join-Path $dir 'logs\latest.log'

    $running = @(Get-GameProcesses -InstanceDir $Path)
    if ($running.Count -gt 0) {
        $ids = ($running | ForEach-Object { $_.Id }) -join ', '
        Stop-WithError "game already running for '$instanceId' (pid $ids); stop it first with -Action stop"
    }

    if ($World) { Set-QuickPlayConfig -MinecraftDir $dir -DryRun:$DryRun }

    $prism = Resolve-PrismLauncher
    $argParts = @('-l', ('"' + $instanceId + '"'))
    if ($Server) { $argParts += @('-s', ('"' + $Server + '"')) }
    if ($World) { $argParts += @('-w', ('"' + $World + '"')) }
    if ($Profile) { $argParts += @('-a', ('"' + $Profile + '"')) }
    if ($Offline) { $argParts += @('-o', ('"' + $Offline + '"')) }
    $argLine = $argParts -join ' '

    if ($DryRun) {
        Write-Output "dry run, would run `"$prism`" $argLine"
        return
    }

    $launchers = @(Get-Process -Name 'prismlauncher' -ErrorAction SilentlyContinue)
    if ($launchers.Count -gt 0 -and -not (Test-RunningLauncherKnows -InstanceId $instanceId)) {
        $ids = ($launchers | ForEach-Object { $_.Id }) -join ', '
        Stop-WithError "the running Prism launcher (pid $ids) has not discovered '$instanceId' (it was started before the instance existed); restart Prism and run launch again"
    }

    $baseline = (Read-LogText -Path $logPath).Length
    if (-not (Test-Path -LiteralPath $agentWorkspace)) {
        New-Item -ItemType Directory -Force -Path $agentWorkspace | Out-Null
    }

    $started = Start-Process -FilePath $prism -ArgumentList $argLine -PassThru
    $launcherPid = $null
    if ($launchers.Count -eq 0) {
        # a second CLI invocation forwards to a running launcher and exits, so only a
        # launcher we started from nothing is ours to close later
        $launcherPid = [int]$started.Id
    }

    $processWait = [Math]::Min(120, $Timeout)
    $processDeadline = (Get-Date).AddSeconds($processWait)
    $game = @()
    while ((Get-Date) -lt $processDeadline) {
        $game = @(Get-GameProcesses -InstanceDir $Path)
        if ($game.Count -gt 0) { break }
        Start-Sleep -Milliseconds 500
    }
    if ($game.Count -eq 0) {
        Stop-WithError "no game process for '$instanceId' within $processWait s (instance id '$instanceId', Prism $prism); check the instance existing in Prism and an account or -Offline"
    }
    if ($game.Count -gt 1) {
        Write-Output "note: $($game.Count) java processes match '$dir'; tracking pid $($game[0].Id)"
    }
    $gamePid = [int]$game[0].Id

    $state = [ordered]@{
        instanceId           = $instanceId
        instancePath         = $Path
        logPath              = $logPath
        mode                 = $Mode
        server               = $Server
        world                = $World
        offline              = $Offline
        profile              = $Profile
        pid                  = $gamePid
        prismPath            = $prism
        prismStartedByScript = $launcherPid
        launchedAt           = (Get-Date).ToString('o')
        waitFor              = $WaitFor
    }
    Save-State -State $state

    Write-Output "launched '$instanceId' pid $gamePid log $logPath"
    if (-not $WaitFor) { return }

    $result = Wait-GameLog -LogPath $logPath -Pattern $WaitFor -BaselineLength $baseline -Timeout $Timeout -ProcessId $gamePid
    if ($result.Status -eq 'matched') {
        Write-Output "matched /$WaitFor/ at line $($result.LineNumber): $($result.Line)"
        return
    }
    if ($result.Status -eq 'exited') {
        Write-Output "FAIL game exited before /$WaitFor/ matched (log $logPath)"
    } else {
        Write-Output "FAIL timed out after $Timeout s waiting for /$WaitFor/ (log $logPath)"
    }
    foreach ($line in Get-RecentErrors -Text $result.Text -Baseline $result.Baseline) { Write-Output "  $line" }
    exit 1
}

function Invoke-Stop {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][int]$Timeout)

    $instanceId = Split-Path -Leaf $Path
    $dir = Join-Path $Path 'minecraft'
    $processes = @(Get-GameProcesses -InstanceDir $Path)

    if ($processes.Count -eq 0) {
        Write-Output "no game process for '$instanceId'"
    } elseif ($DryRun) {
        $ids = ($processes | ForEach-Object { $_.Id }) -join ', '
        Write-Output "dry run, would close game pid $ids (graceful, force after $Timeout s)"
        return
    } else {
        foreach ($entry in $processes) {
            $proc = Get-Process -Id $entry.Id -ErrorAction SilentlyContinue
            if ($proc) {
                $asked = $proc.CloseMainWindow()
                Write-Output "close request sent to pid $($entry.Id) (window found: $asked)"
            }
        }
        $deadline = (Get-Date).AddSeconds($Timeout)
        while ((Get-Date) -lt $deadline -and @(Get-GameProcesses -InstanceDir $Path).Count -gt 0) {
            Start-Sleep -Milliseconds 500
        }
        foreach ($entry in @(Get-GameProcesses -InstanceDir $Path)) {
            Write-Output "force-killing pid $($entry.Id) after $Timeout s"
            Stop-Process -Id $entry.Id -Force -ErrorAction SilentlyContinue
        }
        Start-Sleep -Milliseconds 300
        if (@(Get-GameProcesses -InstanceDir $Path).Count -gt 0) {
            Stop-WithError "game process for '$instanceId' is still running"
        }
        Write-Output "stopped '$instanceId'"
    }

    $state = Read-State
    $launcherPid = Get-StateValue -State $state -Name 'prismStartedByScript'
    if ($null -ne $launcherPid) {
        if ($DryRun) {
            Write-Output "dry run, would close the Prism launcher pid $launcherPid started by the script"
            return
        }
        $launcher = Get-Process -Id ([int]$launcherPid) -ErrorAction SilentlyContinue
        if ($launcher -and $launcher.ProcessName -eq 'prismlauncher') {
            [void]$launcher.CloseMainWindow()
            if (-not $launcher.WaitForExit(5000)) {
                Stop-Process -Id $launcher.Id -Force -ErrorAction SilentlyContinue
            }
            Write-Output "closed Prism launcher pid $launcherPid started by the script"
        }
    }

    if ($state -and -not $DryRun) {
        $updated = [ordered]@{}
        foreach ($property in $state.PSObject.Properties) { $updated[$property.Name] = $property.Value }
        $updated['pid'] = $null
        $updated['prismStartedByScript'] = $null
        Save-State -State $updated
    }
}

function Invoke-Status {
    param([Parameter(Mandatory)][string]$Path)

    $instanceId = Split-Path -Leaf $Path
    $dir = Join-Path $Path 'minecraft'
    Write-Output "instance: $Path ($instanceId)"

    $processes = @(Get-GameProcesses -InstanceDir $Path)
    if ($processes.Count -eq 0) {
        Write-Output 'game:     not running'
    } else {
        foreach ($entry in $processes) {
            Write-Output "game:     running pid $($entry.Id) since $($entry.Started)"
        }
    }

    try {
        $prism = Resolve-PrismLauncher
        $launcherIds = @(Get-Process -Name 'prismlauncher' -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
        if ($launcherIds.Count -gt 0) {
            Write-Output "prism:    $prism (running pid $($launcherIds -join ', '))"
        } else {
            Write-Output "prism:    $prism (not running)"
        }
    } catch {
        Write-Output "prism:    not found ($($_.Exception.Message))"
    }

    $logPath = Join-Path $dir 'logs\latest.log'
    if (Test-Path -LiteralPath $logPath) {
        $info = Get-Item -LiteralPath $logPath
        Write-Output "log:      $logPath ($($info.Length) bytes, written $($info.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
    } else {
        Write-Output "log:      $logPath (missing)"
    }

    $crashes = @(Get-ChildItem -LiteralPath (Join-Path $dir 'crash-reports') -File -Filter '*.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($crashes.Count -eq 0) {
        Write-Output 'crashes:  none'
    } else {
        Write-Output "crashes:  $($crashes.Count), newest $($crashes[0].Name) ($($crashes[0].LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
    }

    $state = Read-State
    if ($state) {
        Write-Output "state:    launchedAt $(Get-StateValue -State $state -Name 'launchedAt') mode $(Get-StateValue -State $state -Name 'mode') pid $(Get-StateValue -State $state -Name 'pid') server '$(Get-StateValue -State $state -Name 'server')' world '$(Get-StateValue -State $state -Name 'world')'"
    } else {
        Write-Output 'state:    none'
    }
}

if ($TimeoutSeconds -lt 0) { throw '-TimeoutSeconds must be 0 or more.' }
if ($Action -in @('provision', 'stop', 'status')) {
    if ($Server -or $World -or $Offline -or $Profile -or $WaitFor) {
        throw '-Server, -World, -Offline, -Profile and -WaitFor only apply to launch and join-server.'
    }
}
if ($Server -and $World) { throw 'Pass either -Server or -World, not both.' }
if ($Action -eq 'join-server' -and -not $Server) { throw '-Action join-server needs -Server <host:port>.' }
if ($Action -eq 'launch' -and $Server) { throw '-Server belongs to -Action join-server; launch with -World for a singleplayer world.' }
if ($WaitFor) {
    try { $null = [regex]::new($WaitFor) } catch { throw "invalid -WaitFor regex: $($_.Exception.Message)" }
}

$instanceDir = Resolve-AgentInstancePath

if ($Action -eq 'provision') {
    Invoke-Provision -Path $instanceDir -Donor $DonorInstancePath
    return
}

Assert-AgentInstance -Path $instanceDir

if ($TimeoutSeconds -gt 0) {
    $timeout = $TimeoutSeconds
} elseif ($Action -eq 'stop') {
    $timeout = 30
} else {
    $timeout = 180
}

if ($Action -eq 'launch') {
    Invoke-Launch -Path $instanceDir -Mode 'launch' -Timeout $timeout
} elseif ($Action -eq 'join-server') {
    Invoke-Launch -Path $instanceDir -Mode 'join-server' -Timeout $timeout
} elseif ($Action -eq 'stop') {
    Invoke-Stop -Path $instanceDir -Timeout $timeout
} elseif ($Action -eq 'status') {
    Invoke-Status -Path $instanceDir
}
