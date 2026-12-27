[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet('health', 'wait', 'status', 'command', 'chat', 'screen', 'screenshot', 'world', 'quit')]
    [string]$Action,

    [string]$InstancePath = '',
    [string]$Token = '',
    [int]$Port = 25560,

    [string]$Command = '',
    [string]$WaitChat = '',
    [int]$Since = 0,
    [string]$Screen = '',
    [string]$Category = '',
    [string]$Out = '',
    [ValidateSet('new', 'load')]
    [string]$Mode = 'load',
    [string]$Name = '',
    [int]$TimeoutSeconds = 0
)

# Client control through the dev-only sighmonk_testkit mod: health, screens, commands,
# chat, screenshots, world new/load and quit, plus waiting for the listener, a chat
# line or a world load. Protocol: docs/agent-testing.md#client-testkit.
#
#   .\scripts\agent-testkit.ps1 -Action wait -TimeoutSeconds 180
#   .\scripts\agent-testkit.ps1 -Action status
#   .\scripts\agent-testkit.ps1 -Action command -Command "sighmonk selfcheck" -WaitChat "sighmonk selfcheck "
#   .\scripts\agent-testkit.ps1 -Action chat -Since 0
#   .\scripts\agent-testkit.ps1 -Action screen -Screen skills -Category base
#   .\scripts\agent-testkit.ps1 -Action screenshot -Out .\.agent\skills.png
#   .\scripts\agent-testkit.ps1 -Action world -Mode load -Name "Agent-smoke"
#   .\scripts\agent-testkit.ps1 -Action quit
#
# The instance is -InstancePath, else the marked Foursworn Agent instance, else the
# one packwiz instance; the token is -Token or minecraft\testkit.token inside it.
# -WaitChat makes command and chat wait for a matching chat line; -TimeoutSeconds
# bounds that wait (and the world wait).

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$markerName = '.foursworn-agent'
$script:tokenValue = ''

try { Add-Type -AssemblyName System.Net.Http -ErrorAction Stop } catch { }

function Stop-WithError {
    param([Parameter(Mandatory)][string]$Message)
    Write-Output "FAIL $Message"
    exit 1
}

function Resolve-DefaultInstance {
    $instancesRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
    $agent = Join-Path $instancesRoot 'Foursworn Agent'
    if (Test-Path -LiteralPath (Join-Path $agent $markerName)) { return $agent }
    $candidates = @(Get-ChildItem -LiteralPath $instancesRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'minecraft\packwiz.json') })
    if ($candidates.Count -eq 1) { return $candidates[0].FullName }
    throw "cannot pick the instance (found $($candidates.Count) packwiz instances); pass -InstancePath"
}

function Get-TestkitToken {
    param([switch]$WaitForFile)
    if ($Token) { return $Token.Trim() }
    $instance = $InstancePath
    if ($instance) {
        $instance = [IO.Path]::GetFullPath($instance).TrimEnd('\', '/')
    } else {
        $instance = Resolve-DefaultInstance
    }
    $path = Join-Path $instance 'minecraft\testkit.token'
    $value = ''
    if (Test-Path -LiteralPath $path) { $value = ([IO.File]::ReadAllText($path)).Trim() }
    if (-not $value) {
        if ($WaitForFile) { return $null }
        if (-not (Test-Path -LiteralPath $path)) {
            Stop-WithError "no testkit token at $path; start the client with the sighmonk_testkit jar and -Dsighmonk.testkit=true (see docs/agent-testing.md#client-testkit)"
        }
        Stop-WithError "the testkit token file $path is empty; restart the client"
    }
    return $value
}

function Invoke-Testkit {
    param(
        [Parameter(Mandatory)][string]$Method,
        [Parameter(Mandatory)][string]$Path,
        [string]$Body = '',
        [int]$TimeoutSec = 30,
        [switch]$Soft
    )
    # HttpClient.Timeout is fixed once a request has been sent, so each call gets
    # its own client.
    $client = [System.Net.Http.HttpClient]::new()
    $client.Timeout = [TimeSpan]::FromSeconds($TimeoutSec)
    try {
        $uri = 'http://127.0.0.1:' + $Port + $Path
        $request = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::new($Method), $uri)
        $request.Headers.TryAddWithoutValidation('Authorization', 'Bearer ' + $script:tokenValue) | Out-Null
        if ($Body) {
            $request.Content = [System.Net.Http.StringContent]::new($Body, [Text.Encoding]::UTF8, 'text/plain')
        }
        try {
            $response = $client.SendAsync($request).GetAwaiter().GetResult()
        } catch {
            $failure = $_.Exception
            if ($failure -is [System.OperationCanceledException]) {
                if ($Soft) { return $null }
                Stop-WithError "testkit did not answer within $TimeoutSec s on 127.0.0.1:$Port"
            }
            $inner = $failure
            while ($inner.InnerException) { $inner = $inner.InnerException }
            if ($Soft) { return $null }
            Stop-WithError "testkit is not answering on 127.0.0.1:$Port ($($inner.Message)); is the client running with the sighmonk_testkit jar and -Dsighmonk.testkit=true?"
        }
        try {
            $bytes = $response.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
            $status = [int]$response.StatusCode
            $contentType = ''
            if ($response.Content.Headers.ContentType) { $contentType = [string]$response.Content.Headers.ContentType.MediaType }
        } finally {
            $response.Dispose()
        }
        $text = ''
        if ($contentType -ne 'image/png') { $text = [Text.Encoding]::UTF8.GetString($bytes) }
        return [pscustomobject]@{ Status = $status; Text = $text; Bytes = $bytes; ContentType = $contentType }
    } finally {
        $client.Dispose()
    }
}

function ConvertFrom-TestkitJson {
    param([Parameter(Mandatory)]$Response)
    if ($Response.Status -ge 400) {
        $message = 'testkit answered HTTP ' + $Response.Status
        try {
            $errorJson = $Response.Text | ConvertFrom-Json
            if ($errorJson.PSObject.Properties['error'] -and $errorJson.error) {
                $message = 'testkit answered HTTP ' + $Response.Status + ': ' + $errorJson.error
            }
        } catch {
        }
        Stop-WithError $message
    }
    try {
        return ($Response.Text | ConvertFrom-Json)
    } catch {
        Stop-WithError "testkit answered with invalid JSON: $($Response.Text)"
    }
}

function Get-ChatSnapshot {
    param([int]$SinceIndex = 0)
    return ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'GET' -Path ('/chat?since=' + $SinceIndex) -TimeoutSec 15)
}

function Get-ChatMessages {
    param($Snapshot)
    if ($null -eq $Snapshot -or -not $Snapshot.PSObject.Properties['messages'] -or $null -eq $Snapshot.messages) { return @() }
    return @($Snapshot.messages)
}

function Format-Flag {
    param($Value)
    if ($Value) { return 'true' }
    return 'false'
}

function Format-Value {
    param($Value)
    if ($null -eq $Value) { return 'none' }
    return [string]$Value
}

if ($TimeoutSeconds -lt 0) { throw '-TimeoutSeconds must be 0 or more.' }
if ($Since -lt 0) { throw '-Since must be 0 or more.' }
if ($Port -lt 1 -or $Port -gt 65535) { throw '-Port must be between 1 and 65535.' }
if ($WaitChat) {
    try { $null = [regex]::new($WaitChat) } catch { throw "invalid -WaitChat regex: $($_.Exception.Message)" }
}
if ($Action -eq 'command' -and -not $Command) { throw '-Action command needs -Command.' }
if ($Action -eq 'screen' -and -not $Screen) { throw '-Action screen needs -Screen (skills or advancements).' }
if ($Action -eq 'world' -and -not $Name) { throw '-Action world needs -Name.' }
if ($Action -in @('health', 'wait', 'status', 'quit') -and ($Command -or $WaitChat -or $Screen -or $Out -or $Name)) {
    throw '-Command, -WaitChat, -Screen, -Out and -Name only apply to command, chat, screen, screenshot and world.'
}

$waitChatTimeout = 30
$waitListenerTimeout = 180
$worldTimeout = 300
if ($TimeoutSeconds -gt 0) {
    $waitChatTimeout = $TimeoutSeconds
    $waitListenerTimeout = $TimeoutSeconds
    $worldTimeout = $TimeoutSeconds
}

if ($Action -eq 'wait') {
    # The listener comes up in mod construction, long before the title screen, and
    # the token file is written at start, so both are re-checked on every poll.
    $started = Get-Date
    $deadline = $started.AddSeconds($waitListenerTimeout)
    $listenerUp = $false
    while ($true) {
        if (-not $Token) { $script:tokenValue = Get-TestkitToken -WaitForFile }
        if ($script:tokenValue) {
            $probe = Invoke-Testkit -Method 'GET' -Path '/health' -TimeoutSec 3 -Soft
            if ($probe -and $probe.Status -eq 200) {
                $listenerUp = $true
                $screensResponse = Invoke-Testkit -Method 'GET' -Path '/screens' -TimeoutSec 5 -Soft
                if ($screensResponse -and $screensResponse.Status -eq 200) {
                    $screens = $screensResponse.Text | ConvertFrom-Json
                    if ($screens.ready) {
                        Write-Output "client ready after $([int]((Get-Date) - $started).TotalSeconds) s: world=$(Format-Value $screens.world) screen=$(Format-Value $screens.currentClass)"
                        exit 0
                    }
                }
            }
        }
        if ((Get-Date) -ge $deadline) {
            if ($listenerUp) {
                Stop-WithError "client was not ready after $waitListenerTimeout s (the testkit listener answers, the loading screen is still up)"
            }
            Stop-WithError "no testkit listener on 127.0.0.1:$Port after $waitListenerTimeout s; is the client running with the sighmonk_testkit jar and -Dsighmonk.testkit=true?"
        }
        Start-Sleep -Milliseconds 1000
    }
}

$script:tokenValue = Get-TestkitToken

if ($Action -eq 'health') {
    $health = ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'GET' -Path '/health' -TimeoutSec 15)
    Write-Output "testkit ok on 127.0.0.1:$Port mod=$($health.mod) thread=$($health.thread)"
    exit 0
}

if ($Action -eq 'status') {
    $screens = ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'GET' -Path '/screens' -TimeoutSec 15)
    Write-Output ('ready:     ' + (Format-Flag $screens.ready))
    Write-Output ('inWorld:   ' + (Format-Flag $screens.inWorld))
    Write-Output ('world:     ' + (Format-Value $screens.world))
    Write-Output ('screen:    ' + (Format-Value $screens.current))
    Write-Output ('class:     ' + (Format-Value $screens.currentClass))
    Write-Output ('available: ' + (@($screens.available) -join ', '))
    exit 0
}

if ($Action -eq 'command') {
    $cursor = 0
    if ($WaitChat) {
        foreach ($message in (Get-ChatMessages (Get-ChatSnapshot -SinceIndex 0))) {
            if ([int]$message.index -gt $cursor) { $cursor = [int]$message.index }
        }
    }
    $json = ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'POST' -Path '/command' -Body $Command -TimeoutSec 20)
    if (-not $WaitChat) {
        Write-Output "sent: $($json.command)"
        exit 0
    }
    $deadline = (Get-Date).AddSeconds($waitChatTimeout)
    while ($true) {
        $matched = $false
        foreach ($message in (Get-ChatMessages (Get-ChatSnapshot -SinceIndex $cursor))) {
            Write-Output ("[{0}] {1}" -f $message.index, $message.text)
            if (-not $matched -and ([string]$message.text -match $WaitChat)) {
                Write-Output "matched /$WaitChat/ at chat index $($message.index)"
                $matched = $true
            }
            if ([int]$message.index -gt $cursor) { $cursor = [int]$message.index }
        }
        if ($matched) { exit 0 }
        if ((Get-Date) -ge $deadline) {
            Stop-WithError "timed out after $waitChatTimeout s waiting for /$WaitChat/ in chat"
        }
        Start-Sleep -Milliseconds 300
    }
}

if ($Action -eq 'chat') {
    $cursor = $Since
    $deadline = (Get-Date).AddSeconds($waitChatTimeout)
    while ($true) {
        $matched = $false
        foreach ($message in (Get-ChatMessages (Get-ChatSnapshot -SinceIndex $cursor))) {
            Write-Output ("[{0}] {1}" -f $message.index, $message.text)
            if ($WaitChat -and -not $matched -and ([string]$message.text -match $WaitChat)) {
                Write-Output "matched /$WaitChat/ at chat index $($message.index)"
                $matched = $true
            }
            if ([int]$message.index -gt $cursor) { $cursor = [int]$message.index }
        }
        if (-not $WaitChat -or $matched) { exit 0 }
        if ((Get-Date) -ge $deadline) {
            Stop-WithError "timed out after $waitChatTimeout s waiting for /$WaitChat/ in chat"
        }
        Start-Sleep -Milliseconds 300
    }
}

if ($Action -eq 'screen') {
    $path = '/screen/' + [uri]::EscapeDataString($Screen)
    if ($Category) { $path = $path + '?category=' + [uri]::EscapeDataString($Category) }
    $json = ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'POST' -Path $path -TimeoutSec 45)
    Write-Output "opened screen: $($json.screen) class=$($json.class)"
    exit 0
}

if ($Action -eq 'screenshot') {
    $target = $Out
    if (-not $target) { $target = 'testkit-screenshot.png' }
    if (-not [IO.Path]::IsPathRooted($target)) { $target = Join-Path (Get-Location).Path $target }
    $response = Invoke-Testkit -Method 'GET' -Path '/screenshot' -TimeoutSec 60
    if ($response.ContentType -ne 'image/png') {
        ConvertFrom-TestkitJson -Response $response | Out-Null
        Stop-WithError "unexpected screenshot answer (content type '$($response.ContentType)')"
    }
    $png = $response.Bytes
    $magic = @(0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)
    $valid = $png.Length -ge 8
    if ($valid) {
        for ($index = 0; $index -lt 8; $index++) {
            if ($png[$index] -ne $magic[$index]) { $valid = $false; break }
        }
    }
    if (-not $valid) { Stop-WithError 'screenshot answer is not a PNG' }
    $parent = Split-Path -Parent $target
    if ($parent -and -not (Test-Path -LiteralPath $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
    [IO.File]::WriteAllBytes($target, $png)
    Write-Output "saved $target ($($png.Length) bytes)"
    exit 0
}

if ($Action -eq 'world') {
    $started = Get-Date
    $postTimeout = [Math]::Max(300, $worldTimeout)
    $path = '/world/' + $Mode + '/' + [uri]::EscapeDataString($Name)
    $json = ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'POST' -Path $path -TimeoutSec $postTimeout)
    $deadline = $started.AddSeconds($worldTimeout)
    while ($true) {
        $screens = ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'GET' -Path '/screens' -TimeoutSec 15)
        if ($screens.inWorld -and $screens.ready -and $null -eq $screens.currentClass) {
            Write-Output "in world '$($json.name)' after $([int]((Get-Date) - $started).TotalSeconds) s"
            exit 0
        }
        if ((Get-Date) -ge $deadline) {
            Stop-WithError "timed out after $worldTimeout s waiting for world '$($json.name)' (inWorld=$(Format-Flag $screens.inWorld) screen=$(Format-Value $screens.currentClass))"
        }
        Start-Sleep -Milliseconds 500
    }
}

if ($Action -eq 'quit') {
    ConvertFrom-TestkitJson -Response (Invoke-Testkit -Method 'POST' -Path '/quit' -TimeoutSec 15) | Out-Null
    Write-Output 'quit requested'
    exit 0
}
