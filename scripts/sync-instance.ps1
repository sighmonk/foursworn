[CmdletBinding()]
param(
    [string]$InstancePath = 'C:\Users\konie\AppData\Roaming\PrismLauncher\instances\Sighmonk Modpack 1.21.1',
    [int]$Port = 0,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$packwiz = Join-Path $root 'tools\packwiz.exe'
$bootstrap = Join-Path $root 'tools\packwiz-installer-bootstrap.jar'
$gameDir = Join-Path $InstancePath 'minecraft'

if (-not (Test-Path -LiteralPath $packwiz) -or -not (Test-Path -LiteralPath $bootstrap)) {
    & (Join-Path $PSScriptRoot 'get-tools.ps1')
}
if (-not (Test-Path -LiteralPath $gameDir)) {
    throw "Not a Prism instance folder (no minecraft subfolder): $InstancePath"
}

$java = if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin\java.exe' } else { $null }
if (-not $java -or -not (Test-Path -LiteralPath $java)) {
    $java = (Get-Command java -ErrorAction Stop).Source
}

& $packwiz refresh
if ($LASTEXITCODE -ne 0) { throw 'packwiz refresh failed' }

if ($Port -eq 0) {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $Port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
    $listener.Stop()
}

$packUrl = "http://localhost:$Port/pack.toml"
Write-Output "pack: $packUrl -> $gameDir"
if ($DryRun) {
    Write-Output "dry run, would execute: `"$java`" -jar `"$bootstrap`" -g $packUrl"
    return
}

$server = Start-Process -FilePath $packwiz -ArgumentList @('serve', '--port', "$Port") -WorkingDirectory $root -PassThru -WindowStyle Hidden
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
    if (-not $ready) { throw "packwiz serve did not answer on port $Port" }

    Push-Location -LiteralPath $gameDir
    try {
        & $java -jar $bootstrap -g $packUrl
        if ($LASTEXITCODE -ne 0) { throw "packwiz-installer exited with $LASTEXITCODE" }
    } finally {
        Pop-Location
    }
} finally {
    if (-not $server.HasExited) { Stop-Process -Id $server.Id -Force }
}
