[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('provision', 'start', 'stop', 'status', 'command', 'world', 'destroy')]
    [string]$Action,

    [string]$ServerDir = '',
    [string]$Command = '',
    [string]$Commands = '',
    [string]$WaitFor = '',
    [string]$Name = '',
    [string]$Seed = '',
    [switch]$Reset,
    [int]$Port = 25565,
    [int]$RconPort = 25575,
    [int]$MemoryMB = 4096,
    [int]$TimeoutSeconds = 0,
    [switch]$SkipSync,
    [switch]$DryRun
)

# Headless dedicated server for agent tests, under the gitignored .agent\server: the
# NeoForge version is read from pack.toml, the server side of the pack is installed
# with packwiz-installer -s server, and RCON on loopback is configured with a
# generated password that stays out of git. See docs/tooling.md#agent-serverps1.
#
#   .\scripts\agent-server.ps1 -Action provision -DryRun
#   .\scripts\agent-server.ps1 -Action provision
#   .\scripts\agent-server.ps1 -Action world -Name smoke -Seed 1234 -Reset
#   .\scripts\agent-server.ps1 -Action start -TimeoutSeconds 420
#   .\scripts\agent-server.ps1 -Action command -Command "list"
#   .\scripts\agent-server.ps1 -Action command -Command "execute in minecraft:the_nether run tp @a 0 80 0"
#   .\scripts\agent-server.ps1 -Action stop
#   .\scripts\agent-server.ps1 -Action status
#   .\scripts\agent-server.ps1 -Action destroy

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
if (-not $ServerDir) { $ServerDir = Join-Path $root '.agent\server' }
$ServerDir = [IO.Path]::GetFullPath($ServerDir).TrimEnd('\', '/')
$agentDir = [IO.Path]::GetFullPath((Join-Path $root '.agent'))
$statePath = Join-Path $ServerDir 'agent-server-state.json'
$passwordPath = Join-Path $ServerDir 'rcon.password'
$seedGiven = $PSBoundParameters.ContainsKey('Seed')

function Stop-WithError {
    param([Parameter(Mandatory)][string]$Message)
    Write-Output $Message
    exit 1
}

function Get-PackPins {
    $packToml = Join-Path $root 'pack.toml'
    if (-not (Test-Path -LiteralPath $packToml)) { throw "pack.toml not found: $packToml" }
    $text = Get-Content -LiteralPath $packToml -Raw
    $minecraft = [regex]::Match($text, '(?m)^\s*minecraft\s*=\s*"([^"]+)"').Groups[1].Value
    $neoforge = [regex]::Match($text, '(?m)^\s*neoforge\s*=\s*"([^"]+)"').Groups[1].Value
    if (-not $minecraft -or -not $neoforge) { throw 'pack.toml [versions] is missing minecraft or neoforge' }
    return [pscustomobject]@{ Minecraft = $minecraft; NeoForge = $neoforge }
}

function Get-JavaPath {
    $java = $null
    if ($env:JAVA_HOME) { $java = Join-Path $env:JAVA_HOME 'bin\java.exe' }
    if (-not $java -or -not (Test-Path -LiteralPath $java)) {
        $java = (Get-Command java -ErrorAction Stop).Source
    }
    return $java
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

function Wait-ServerLog {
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
        Start-Sleep -Milliseconds 400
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

function Read-Properties {
    param([Parameter(Mandatory)][string]$Path)
    $values = [ordered]@{}
    if (-not (Test-Path -LiteralPath $Path)) { return $values }
    foreach ($line in @(Get-Content -LiteralPath $Path)) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith('#')) { continue }
        $eq = $trimmed.IndexOf('=')
        if ($eq -lt 1) { continue }
        $values[$trimmed.Substring(0, $eq)] = $trimmed.Substring($eq + 1)
    }
    return $values
}

function Set-Properties {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)]$Updates
    )
    $lines = @()
    if (Test-Path -LiteralPath $Path) { $lines = @(Get-Content -LiteralPath $Path) }
    $out = New-Object System.Collections.ArrayList
    $seen = @{}
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        $eq = $trimmed.IndexOf('=')
        if ($trimmed -and -not $trimmed.StartsWith('#') -and $eq -gt 0) {
            $key = $trimmed.Substring(0, $eq)
            if ($Updates.Contains($key)) {
                [void]$out.Add("$key=$($Updates[$key])")
                $seen[$key] = $true
                continue
            }
        }
        [void]$out.Add($line)
    }
    foreach ($key in $Updates.Keys) {
        if (-not $seen.ContainsKey($key)) { [void]$out.Add("$key=$($Updates[$key])") }
    }
    $text = (@($out) -join "`r`n") + "`r`n"
    $before = ''
    if (Test-Path -LiteralPath $Path) { $before = Get-Content -LiteralPath $Path -Raw }
    if ($before -eq $text) { return $false }
    [IO.File]::WriteAllText($Path, $text, [Text.UTF8Encoding]::new($false))
    return $true
}

function Get-OrCreateRconPassword {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path -LiteralPath $Path) {
        $existing = (Get-Content -LiteralPath $Path -Raw).Trim()
        if ($existing) { return $existing }
    }
    $bytes = New-Object byte[] 24
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    $password = -join ($bytes | ForEach-Object { $_.ToString('x2') })
    [IO.File]::WriteAllText($Path, $password, [Text.UTF8Encoding]::new($false))
    return $password
}

function Get-RemoteFile {
    param([Parameter(Mandatory)][string]$Url, [Parameter(Mandatory)][string]$Path)
    if (Test-Path -LiteralPath $Path) { return }
    $parent = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    $tmp = "$Path.download"
    Invoke-WebRequest -Uri $Url -OutFile $tmp -UseBasicParsing
    Move-Item -LiteralPath $tmp -Destination $Path -Force
    Write-Output "+ downloaded $Url -> $Path"
}

function Save-ServerState {
    param([Parameter(Mandatory)]$State)
    $json = $State | ConvertTo-Json -Depth 4
    [IO.File]::WriteAllText($statePath, $json + "`n", [Text.UTF8Encoding]::new($false))
}

function Get-ServerProcess {
    if (-not (Test-Path -LiteralPath $statePath)) { return $null }
    $state = $null
    try { $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json } catch { return $null }
    $pidProperty = $state.PSObject.Properties['pid']
    if ($null -eq $pidProperty -or -not $pidProperty.Value) { return $null }
    $proc = Get-Process -Id ([int]$pidProperty.Value) -ErrorAction SilentlyContinue
    if (-not $proc) { return $null }
    if ($proc.ProcessName -ne 'java' -and $proc.ProcessName -ne 'javaw') { return $null }
    # the epoch count is a plain JSON number on both PowerShell 5.1 and 7; the ISO
    # startedAt string is rewritten into a DateTime by ConvertFrom-Json on 7 only
    $epochProperty = $state.PSObject.Properties['startedEpoch']
    if ($null -eq $epochProperty -or -not $epochProperty.Value) { return $null }
    $recorded = [DateTimeOffset]::FromUnixTimeSeconds([int64]$epochProperty.Value).LocalDateTime
    if ([Math]::Abs(($proc.StartTime - $recorded).TotalSeconds) -gt 10) { return $null }
    return $proc
}

function Get-RconSettings {
    $props = Read-Properties -Path (Join-Path $ServerDir 'server.properties')
    $password = ''
    if ($props.Contains('rcon.password')) { $password = [string]$props['rcon.password'] }
    if (-not $password -and (Test-Path -LiteralPath $passwordPath)) {
        $password = (Get-Content -LiteralPath $passwordPath -Raw).Trim()
    }
    if (-not $password) { Stop-WithError "no RCON password in $ServerDir; run -Action provision first" }
    $rconPortValue = 25575
    if ($props.Contains('rcon.port')) {
        $parsed = 0
        if ([int]::TryParse([string]$props['rcon.port'], [ref]$parsed) -and $parsed -gt 0) { $rconPortValue = $parsed }
    }
    return [pscustomobject]@{ Port = $rconPortValue; Password = $password }
}

function Invoke-ServerSync {
    $packwiz = Join-Path $root 'tools\packwiz.exe'
    $bootstrap = Join-Path $root 'tools\packwiz-installer-bootstrap.jar'
    if (-not (Test-Path -LiteralPath $packwiz) -or -not (Test-Path -LiteralPath $bootstrap)) {
        & (Join-Path $PSScriptRoot 'get-tools.ps1')
    }
    $java = Get-JavaPath
    if ($DryRun) {
        Write-Output "dry run, would run: `"$java`" -jar `"$bootstrap`" -g -s server <pack-url> in $ServerDir"
        return
    }
    & $packwiz refresh
    if ($LASTEXITCODE -ne 0) { throw 'packwiz refresh failed' }

    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $servePort = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
    $listener.Stop()
    $packUrl = "http://localhost:$servePort/pack.toml"

    $serve = Start-Process -FilePath $packwiz -ArgumentList @('serve', '--port', "$servePort") -WorkingDirectory $root -PassThru -WindowStyle Hidden
    try {
        $ready = $false
        for ($i = 0; $i -lt 60; $i++) {
            try {
                Invoke-WebRequest -Uri $packUrl -UseBasicParsing -TimeoutSec 2 | Out-Null
                $ready = $true
                break
            } catch {
                Start-Sleep -Milliseconds 500
            }
        }
        if (-not $ready) { throw "packwiz serve did not answer on port $servePort" }

        Push-Location -LiteralPath $ServerDir
        try {
            & $java -jar $bootstrap -g -s server $packUrl
            if ($LASTEXITCODE -ne 0) { throw "packwiz-installer exited with $LASTEXITCODE" }
        } finally {
            Pop-Location
        }
    } finally {
        if (-not $serve.HasExited) { Stop-Process -Id $serve.Id -Force }
    }
}

function Invoke-Provision {
    $pins = Get-PackPins

    if (-not (Test-Path -LiteralPath $ServerDir)) {
        if ($DryRun) {
            Write-Output "dry run, would create $ServerDir"
        } else {
            New-Item -ItemType Directory -Force -Path $ServerDir | Out-Null
            Write-Output "+ created $ServerDir"
        }
    } else {
        Write-Output "= unchanged $ServerDir"
    }

    $versionFile = Join-Path $ServerDir 'neoforge.version'
    $argsFile = Join-Path $ServerDir "libraries\net\neoforged\neoforge\$($pins.NeoForge)\win_args.txt"
    $installed = (Test-Path -LiteralPath $versionFile) -and ((Get-Content -LiteralPath $versionFile -Raw).Trim() -eq $pins.NeoForge) -and (Test-Path -LiteralPath $argsFile)
    if ($installed) {
        Write-Output "= unchanged neoforge $($pins.NeoForge)"
    } elseif ($DryRun) {
        Write-Output "dry run, would download and install neoforge $($pins.NeoForge) into $ServerDir"
    } else {
        $java = Get-JavaPath
        $installer = Join-Path $agentDir "cache\neoforge-$($pins.NeoForge)-installer.jar"
        $url = "https://maven.neoforged.net/releases/net/neoforged/neoforge/$($pins.NeoForge)/neoforge-$($pins.NeoForge)-installer.jar"
        Get-RemoteFile -Url $url -Path $installer
        Write-Output "installing neoforge $($pins.NeoForge) into $ServerDir"
        Push-Location -LiteralPath $ServerDir
        try {
            & $java -jar $installer --installServer
            if ($LASTEXITCODE -ne 0) { throw "neoforge installer exited with $LASTEXITCODE" }
        } finally {
            Pop-Location
        }
        if (-not (Test-Path -LiteralPath $argsFile)) { throw "neoforge installer did not produce $argsFile" }
        [IO.File]::WriteAllText($versionFile, $pins.NeoForge, [Text.UTF8Encoding]::new($false))
        Write-Output "+ installed neoforge $($pins.NeoForge)"
    }

    $eulaPath = Join-Path $ServerDir 'eula.txt'
    if ((Test-Path -LiteralPath $eulaPath) -and ((Get-Content -LiteralPath $eulaPath -Raw) -match '(?m)^\s*eula\s*=\s*true\s*$')) {
        Write-Output '= unchanged eula.txt'
    } elseif ($DryRun) {
        Write-Output "dry run, would accept the Minecraft EULA in $eulaPath"
    } else {
        [IO.File]::WriteAllText($eulaPath, "# Accepted for the local agent test server only.`neula=true`n", [Text.UTF8Encoding]::new($false))
        Write-Output "+ accepted eula.txt"
    }

    $propsPath = Join-Path $ServerDir 'server.properties'
    if ($DryRun) {
        if (-not (Test-Path -LiteralPath $passwordPath)) { Write-Output "dry run, would generate $passwordPath" }
        Write-Output "dry run, would write server.properties: enable-rcon=true, rcon.port=$RconPort, online-mode=false, server-port=$Port"
    } else {
        $password = Get-OrCreateRconPassword -Path $passwordPath
        $updates = [ordered]@{
            'enable-rcon'   = 'true'
            'rcon.port'     = "$RconPort"
            'rcon.password' = $password
            'online-mode'   = 'false'
            'server-port'   = "$Port"
            'motd'          = 'Foursworn Agent Server'
        }
        if (-not (Test-Path -LiteralPath $propsPath)) {
            $updates['level-name'] = 'world'
            $updates['level-seed'] = ''
            $updates['view-distance'] = '6'
            $updates['simulation-distance'] = '6'
        }
        if (Set-Properties -Path $propsPath -Updates $updates) {
            Write-Output "+ wrote $propsPath"
        } else {
            Write-Output "= unchanged $propsPath"
        }
    }

    if ($SkipSync) {
        Write-Output 'skip pack sync (-SkipSync)'
    } else {
        Invoke-ServerSync
    }
}

function Invoke-Start {
    $timeout = 420
    if ($TimeoutSeconds -gt 0) { $timeout = $TimeoutSeconds }

    $pins = Get-PackPins
    $argsFile = Join-Path $ServerDir "libraries\net\neoforged\neoforge\$($pins.NeoForge)\win_args.txt"
    if (-not (Test-Path -LiteralPath $argsFile)) {
        Stop-WithError "server not provisioned: $argsFile is missing (run -Action provision)"
    }
    $running = Get-ServerProcess
    if ($running) { Stop-WithError "server already running (pid $($running.Id)); stop it first with -Action stop" }

    $java = Get-JavaPath
    $relativeArgs = "@libraries/net/neoforged/neoforge/$($pins.NeoForge)/win_args.txt"
    $jvmArgsPath = Join-Path $ServerDir 'user_jvm_args.txt'
    $stdoutPath = Join-Path $ServerDir 'agent-stdout.log'
    $stderrPath = Join-Path $ServerDir 'agent-stderr.log'
    $logPath = Join-Path $ServerDir 'logs\latest.log'

    if ($DryRun) {
        Write-Output "dry run, would write $jvmArgsPath (-Xms1024m -Xmx${MemoryMB}m)"
        Write-Output "dry run, would run `"$java`" @user_jvm_args.txt $relativeArgs nogui in $ServerDir"
        return
    }

    [IO.File]::WriteAllText($jvmArgsPath, "-Xms1024m`n-Xmx${MemoryMB}m`n", [Text.UTF8Encoding]::new($false))
    $baseline = (Read-LogText -Path $logPath).Length
    $props = Read-Properties -Path (Join-Path $ServerDir 'server.properties')
    $worldName = 'world'
    if ($props.Contains('level-name') -and $props['level-name']) { $worldName = [string]$props['level-name'] }

    $started = Start-Process -FilePath $java -ArgumentList "@user_jvm_args.txt $relativeArgs nogui" -WorkingDirectory $ServerDir -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
    $state = [ordered]@{
        pid          = [int]$started.Id
        startedAt    = (Get-Date).ToString('o')
        startedEpoch = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        serverDir    = $ServerDir
        memoryMB     = $MemoryMB
        world        = $worldName
    }
    Save-ServerState -State $state
    Write-Output "starting server pid $($started.Id) (log $logPath)"

    $result = Wait-ServerLog -LogPath $logPath -Pattern 'Done \(' -BaselineLength $baseline -Timeout $timeout -ProcessId ([int]$started.Id)
    if ($result.Status -eq 'matched') {
        Write-Output "server ready at line $($result.LineNumber): $($result.Line)"
        return
    }
    if ($result.Status -eq 'exited') {
        Write-Output "FAIL server exited before 'Done (' appeared (log $logPath)"
    } else {
        Write-Output "FAIL timed out after $timeout s waiting for 'Done (': pid $($started.Id) is still running, check -Action status or -Action stop"
    }
    foreach ($line in Get-RecentErrors -Text $result.Text -Baseline $result.Baseline) { Write-Output "  $line" }
    foreach ($line in @(Get-Content -LiteralPath $stderrPath -Tail 5 -ErrorAction SilentlyContinue)) { Write-Output "  stderr: $line" }
    exit 1
}

function Invoke-Stop {
    $timeout = 120
    if ($TimeoutSeconds -gt 0) { $timeout = $TimeoutSeconds }

    $proc = Get-ServerProcess
    if (-not $proc) {
        Write-Output 'no server process'
        if ((Test-Path -LiteralPath $statePath) -and -not $DryRun) { Remove-Item -LiteralPath $statePath -Force }
        return
    }
    if ($DryRun) {
        Write-Output "dry run, would stop server pid $($proc.Id) over RCON and wait up to $timeout s"
        return
    }

    $rcon = Get-RconSettings
    $console = Join-Path $PSScriptRoot 'server-console.ps1'
    Write-Output "stopping server pid $($proc.Id) over RCON"
    try {
        & $console -Port $rcon.Port -Password $rcon.Password -Command 'stop' -ReadTimeoutSeconds 5 2>&1 | Out-Null
    } catch {
        Write-Output "RCON stop failed: $($_.Exception.Message)"
    }

    $deadline = (Get-Date).AddSeconds($timeout)
    while ((Get-Date) -lt $deadline -and -not $proc.HasExited) { Start-Sleep -Milliseconds 500 }
    if (-not $proc.HasExited) {
        Write-Output "server did not stop within $timeout s; killing pid $($proc.Id)"
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
        Write-Output "killed pid $($proc.Id)"
    } else {
        Write-Output "stopped server pid $($proc.Id)"
    }
    Remove-Item -LiteralPath $statePath -Force -ErrorAction SilentlyContinue
}

function Invoke-ServerCommand {
    if (-not $Command -and -not $Commands) { throw '-Action command needs -Command <text> or -Commands <file>.' }
    if ($Command -and $Commands) { throw 'Pass either -Command or -Commands, not both.' }
    if ($WaitFor -and -not $Command) { throw '-WaitFor works with -Command only.' }

    $rcon = Get-RconSettings
    $console = Join-Path $PSScriptRoot 'server-console.ps1'
    $arguments = @{ Port = $rcon.Port; Password = $rcon.Password }
    if ($Command) { $arguments['Command'] = $Command } else { $arguments['Commands'] = $Commands }
    if ($WaitFor) {
        $arguments['WaitFor'] = $WaitFor
        if ($TimeoutSeconds -gt 0) { $arguments['TimeoutSeconds'] = $TimeoutSeconds }
    }
    & $console @arguments
    exit $LASTEXITCODE
}

function Invoke-World {
    if (Get-ServerProcess) { Stop-WithError 'stop the server first (-Action stop): level-name and level-seed are read at start' }
    $propsPath = Join-Path $ServerDir 'server.properties'
    if (-not (Test-Path -LiteralPath $propsPath)) {
        Stop-WithError "server not provisioned: $propsPath is missing (run -Action provision)"
    }

    $props = Read-Properties -Path $propsPath
    $name = $Name
    if (-not $name) {
        $name = 'world'
        if ($props.Contains('level-name') -and $props['level-name']) { $name = [string]$props['level-name'] }
    }
    if ($name -notmatch '^[A-Za-z0-9_.-]+$') { throw "invalid world name '$name' (letters, digits, dot, dash, underscore)" }
    $worldDir = Join-Path $ServerDir $name

    $updates = [ordered]@{ 'level-name' = $name }
    if ($seedGiven) { $updates['level-seed'] = $Seed }

    if ($DryRun) {
        Write-Output "dry run, would set level-name=$name in $propsPath"
        if ($seedGiven) { Write-Output "dry run, would set level-seed=$Seed" }
        if ($Reset) { Write-Output "dry run, would delete $worldDir" }
        return
    }

    if (Set-Properties -Path $propsPath -Updates $updates) {
        Write-Output "+ updated $propsPath"
    }
    if ($Reset) {
        if (Test-Path -LiteralPath $worldDir) {
            Remove-Item -LiteralPath $worldDir -Recurse -Force
            Write-Output "+ deleted $worldDir"
        }
    } elseif ($seedGiven -and (Test-Path -LiteralPath $worldDir)) {
        Write-Output "note: $worldDir already exists; level-seed applies only when the world is generated, pass -Reset to regenerate"
    }

    $seedText = '(unchanged)'
    if ($seedGiven) { if ($Seed) { $seedText = $Seed } else { $seedText = '(random)' } }
    Write-Output "world: $name seed: $seedText folder: $worldDir"
}

function Invoke-Destroy {
    if (Get-ServerProcess) { Stop-WithError 'stop the server first (-Action stop)' }
    if (-not $ServerDir.StartsWith($agentDir + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw "refusing to delete a directory outside .agent: $ServerDir"
    }
    if (-not (Test-Path -LiteralPath $ServerDir)) {
        Write-Output "nothing to destroy: $ServerDir"
        return
    }
    if ($DryRun) {
        Write-Output "dry run, would remove $ServerDir"
        return
    }
    Remove-Item -LiteralPath $ServerDir -Recurse -Force
    Write-Output "removed $ServerDir"
}

function Invoke-Status {
    $pins = Get-PackPins
    Write-Output "server:   $ServerDir"
    if (-not (Test-Path -LiteralPath $ServerDir)) {
        Write-Output 'state:    not provisioned'
        return
    }
    $versionFile = Join-Path $ServerDir 'neoforge.version'
    if (Test-Path -LiteralPath $versionFile) {
        Write-Output "neoforge: $((Get-Content -LiteralPath $versionFile -Raw).Trim()) (minecraft $($pins.Minecraft))"
    } else {
        Write-Output 'neoforge: not installed'
    }

    $proc = Get-ServerProcess
    if ($proc) {
        Write-Output "game:     running pid $($proc.Id) since $($proc.StartTime.ToString('yyyy-MM-dd HH:mm:ss'))"
    } else {
        Write-Output 'game:     not running'
    }

    $props = Read-Properties -Path (Join-Path $ServerDir 'server.properties')
    $portValue = '?'
    $rconValue = '?'
    $worldValue = '?'
    $seedValue = ''
    if ($props.Contains('server-port')) { $portValue = [string]$props['server-port'] }
    if ($props.Contains('rcon.port')) { $rconValue = [string]$props['rcon.port'] }
    if ($props.Contains('level-name')) { $worldValue = [string]$props['level-name'] }
    if ($props.Contains('level-seed')) { $seedValue = [string]$props['level-seed'] }
    if ($seedValue) { $seedValue = ", seed $seedValue" } else { $seedValue = ', seed (random)' }
    Write-Output "config:   port $portValue, rcon $rconValue, world $worldValue$seedValue"

    $logPath = Join-Path $ServerDir 'logs\latest.log'
    if (Test-Path -LiteralPath $logPath) {
        $info = Get-Item -LiteralPath $logPath
        Write-Output "log:      $logPath ($($info.Length) bytes, written $($info.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
    } else {
        Write-Output "log:      $logPath (missing)"
    }

    $crashes = @(Get-ChildItem -LiteralPath (Join-Path $ServerDir 'crash-reports') -File -Filter '*.txt' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending)
    if ($crashes.Count -eq 0) {
        Write-Output 'crashes:  none'
    } else {
        Write-Output "crashes:  $($crashes.Count), newest $($crashes[0].Name) ($($crashes[0].LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))"
    }
}

if ($TimeoutSeconds -lt 0) { throw '-TimeoutSeconds must be 0 or more.' }
if ($MemoryMB -lt 1024) { throw '-MemoryMB must be at least 1024.' }
if ($Action -ne 'world' -and ($Name -or $Seed -or $Reset)) {
    throw '-Name, -Seed and -Reset belong to -Action world.'
}

if ($Action -eq 'provision') {
    Invoke-Provision
} elseif ($Action -eq 'start') {
    Invoke-Start
} elseif ($Action -eq 'stop') {
    Invoke-Stop
} elseif ($Action -eq 'command') {
    Invoke-ServerCommand
} elseif ($Action -eq 'world') {
    Invoke-World
} elseif ($Action -eq 'destroy') {
    Invoke-Destroy
} elseif ($Action -eq 'status') {
    Invoke-Status
}
