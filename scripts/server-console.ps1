[CmdletBinding()]
param(
    [string]$Server = '',
    [int]$Port = 0,
    [string]$Password = '',
    [string]$Command = '',
    [string]$WaitFor = '',
    [int]$TimeoutSeconds = 30,
    [string]$Commands = '',
    [int]$ReadTimeoutSeconds = 10
)

# Minimal RCON client for the dedicated server described in docs/playtest.md. It
# never starts or stops the server and never writes credentials anywhere.
#
#   .\scripts\server-console.ps1 -Command "list"
#   .\scripts\server-console.ps1 -Command "kubejs reload" -WaitFor "Reloaded"
#   .\scripts\server-console.ps1 -Commands .\smoke-commands.txt
#
# Host, port and password fall back to FOURSWORN_RCON_HOST, FOURSWORN_RCON_PORT and
# FOURSWORN_RCON_PASSWORD.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not $Server) {
    $Server = if ($env:FOURSWORN_RCON_HOST) { $env:FOURSWORN_RCON_HOST } else { '127.0.0.1' }
}
if ($Port -eq 0) {
    $envPort = 0
    if ($env:FOURSWORN_RCON_PORT -and [int]::TryParse($env:FOURSWORN_RCON_PORT, [ref]$envPort) -and $envPort -gt 0) {
        $Port = $envPort
    } else {
        $Port = 25575
    }
}
if (-not $Password) { $Password = $env:FOURSWORN_RCON_PASSWORD }
if (-not $Password) {
    throw 'RCON password missing: set FOURSWORN_RCON_PASSWORD or pass -Password (never commit it)'
}

if ($Commands) {
    if ($Command) { throw 'Pass either -Command or -Commands, not both.' }
    if ($WaitFor) { throw '-WaitFor works with -Command; a commands file runs its commands in order once.' }
    if (-not (Test-Path -LiteralPath $Commands)) { throw "commands file not found: $Commands" }
    $scriptLines = @(Get-Content -LiteralPath $Commands |
        Where-Object { $_.Trim() -and -not $_.TrimStart().StartsWith('#') } |
        ForEach-Object { $_.Trim() })
    if ($scriptLines.Count -eq 0) { throw "commands file has no commands: $Commands" }
} elseif ($Command) {
    if ($WaitFor) {
        try { $null = [regex]::new($WaitFor) } catch { throw "invalid -WaitFor regex: $($_.Exception.Message)" }
        if ($TimeoutSeconds -lt 1) { throw '-TimeoutSeconds must be at least 1' }
    }
} else {
    throw 'Nothing to run: pass -Command <text> or -Commands <file>.'
}

function Send-RconPacket {
    param(
        [Parameter(Mandatory)] [System.IO.Stream]$Stream,
        [Parameter(Mandatory)] [int]$Id,
        [Parameter(Mandatory)] [int]$Type,
        [Parameter(Mandatory)] [AllowEmptyString()] [string]$Body
    )

    $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($Body)
    $length = 4 + 4 + $bodyBytes.Length + 2
    $buffer = New-Object byte[] ($length + 4)
    [BitConverter]::GetBytes([int]$length).CopyTo($buffer, 0)
    [BitConverter]::GetBytes([int]$Id).CopyTo($buffer, 4)
    [BitConverter]::GetBytes([int]$Type).CopyTo($buffer, 8)
    $bodyBytes.CopyTo($buffer, 12)
    $Stream.Write($buffer, 0, $buffer.Length)
    $Stream.Flush()
}

function Read-Exact {
    param(
        [Parameter(Mandatory)] [System.IO.Stream]$Stream,
        [Parameter(Mandatory)] [int]$Count
    )

    $buffer = New-Object byte[] $Count
    $offset = 0
    while ($offset -lt $Count) {
        $read = $Stream.Read($buffer, $offset, $Count - $offset)
        if ($read -le 0) { throw 'RCON connection closed by the server' }
        $offset += $read
    }
    return ,$buffer
}

function Read-RconPacket {
    param([Parameter(Mandatory)] [System.IO.Stream]$Stream)

    $lengthBytes = Read-Exact -Stream $Stream -Count 4
    $length = [BitConverter]::ToInt32($lengthBytes, 0)
    if ($length -lt 10 -or $length -gt 1048576) { throw "invalid RCON packet length: $length" }
    $payload = Read-Exact -Stream $Stream -Count $length
    $id = [BitConverter]::ToInt32($payload, 0)
    $type = [BitConverter]::ToInt32($payload, 4)
    $textLength = $length - 10
    if ($textLength -lt 0) { $textLength = 0 }
    $body = [System.Text.Encoding]::UTF8.GetString($payload, 8, $textLength)
    return [pscustomobject]@{ Id = $id; Type = $type; Body = $body }
}

function Invoke-RconCommand {
    param(
        [Parameter(Mandatory)] [System.IO.Stream]$Stream,
        [Parameter(Mandatory)] [int]$Id,
        [Parameter(Mandatory)] [string]$Text,
        [Parameter(Mandatory)] [int]$ReadTimeoutMs
    )

    $Stream.ReadTimeout = $ReadTimeoutMs
    Send-RconPacket -Stream $Stream -Id $Id -Type 2 -Body $Text
    try {
        $first = Read-RconPacket -Stream $Stream
    } catch [System.IO.IOException] {
        throw "timed out waiting for the RCON response to '$Text'"
    }
    if ($first.Id -ne $Id) { throw "RCON response id mismatch: expected $Id, got $($first.Id)" }

    $parts = New-Object System.Collections.ArrayList
    [void]$parts.Add($first.Body)

    # A long response is split across packets; keep reading fragments until the
    # server goes quiet for a moment.
    $Stream.ReadTimeout = 250
    while ($true) {
        try {
            $packet = Read-RconPacket -Stream $Stream
        } catch [System.IO.IOException] {
            break
        }
        if ($packet.Id -ne $Id) { throw "RCON response id mismatch: expected $Id, got $($packet.Id)" }
        [void]$parts.Add($packet.Body)
    }
    $Stream.ReadTimeout = $ReadTimeoutMs
    return ($parts -join '')
}

$client = New-Object System.Net.Sockets.TcpClient
$stream = $null
$exitCode = 0

try {
    $connect = $client.BeginConnect($Server, $Port, $null, $null)
    if (-not $connect.AsyncWaitHandle.WaitOne(5000)) {
        throw "RCON connection to ${Server}:$Port timed out"
    }
    $client.EndConnect($connect)
    $client.SendTimeout = 5000
    $client.ReceiveTimeout = $ReadTimeoutSeconds * 1000
    $stream = $client.GetStream()
    $readTimeoutMs = $ReadTimeoutSeconds * 1000

    $authId = 1
    Send-RconPacket -Stream $stream -Id $authId -Type 3 -Body $Password
    while ($true) {
        $reply = Read-RconPacket -Stream $stream
        if ($reply.Id -eq -1) { throw 'RCON authentication failed: wrong password' }
        if ($reply.Type -eq 2) {
            if ($reply.Id -ne $authId) { throw "unexpected RCON auth response id: $($reply.Id)" }
            break
        }
        if ($reply.Type -ne 0) { throw "unexpected RCON packet type during auth: $($reply.Type)" }
    }

    $nextId = 2
    if ($Commands) {
        foreach ($line in $scriptLines) {
            Write-Output "> $line"
            $response = Invoke-RconCommand -Stream $stream -Id $nextId -Text $line -ReadTimeoutMs $readTimeoutMs
            $nextId++
            if ($response) { Write-Output $response.TrimEnd() }
        }
    } elseif ($WaitFor) {
        $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
        $lastResponse = ''
        while ($true) {
            $lastResponse = Invoke-RconCommand -Stream $stream -Id $nextId -Text $Command -ReadTimeoutMs $readTimeoutMs
            $nextId++
            if ([regex]::IsMatch($lastResponse, $WaitFor)) {
                Write-Output $lastResponse.TrimEnd()
                break
            }
            if ((Get-Date) -ge $deadline) {
                Write-Output "timed out after $TimeoutSeconds s waiting for /$WaitFor/ after '$Command'"
                if ($lastResponse) { Write-Output "last response: $($lastResponse.TrimEnd())" }
                $exitCode = 1
                break
            }
            Start-Sleep -Milliseconds 500
        }
    } else {
        $response = Invoke-RconCommand -Stream $stream -Id $nextId -Text $Command -ReadTimeoutMs $readTimeoutMs
        if ($response) { Write-Output $response.TrimEnd() }
    }
} finally {
    if ($stream) { $stream.Close() }
    $client.Close()
}

exit $exitCode
