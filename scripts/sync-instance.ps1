[CmdletBinding()]
param(
    [string]$InstancePath = "$env:APPDATA\PrismLauncher\instances\Foursworn 1.21.1",
    [int]$Port = 0,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$packwiz = Join-Path $root 'tools\packwiz.exe'
$bootstrap = Join-Path $root 'tools\packwiz-installer-bootstrap.jar'
$gameDir = Join-Path $InstancePath 'minecraft'

# Pinned shader. Complementary Reimagined is a custom licence: the pack never
# redistributes it, the sync downloads the official Modrinth file and verifies it.
$shaderName = 'ComplementaryReimagined_r5.10.1.zip'
$shaderUrl = 'https://cdn.modrinth.com/data/HVnmMxH1/versions/fokAwHpM/ComplementaryReimagined_r5.10.1.zip'
$shaderSha512 = '0dd864b05e7682b7321111ffce667b7599bf61f8e99a53790a5fd6911cd16809e4b8f381b5d6b316e930e14eafafe1eb8b6e69a99c51459f931078edb224321e'

function Install-Shader {
    param(
        [Parameter(Mandatory)] [string]$GameDir,
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string]$Url,
        [Parameter(Mandatory)] [string]$Sha512,
        [switch]$DryRun
    )

    $shaderDir = Join-Path $GameDir 'shaderpacks'
    $target = Join-Path $shaderDir $Name
    $irisFile = Join-Path $GameDir 'config\iris.properties'

    if (Test-Path -LiteralPath $target) {
        $current = (Get-FileHash -LiteralPath $target -Algorithm SHA512).Hash.ToLowerInvariant()
    } else {
        $current = $null
    }

    if ($current -eq $Sha512) {
        Write-Output "shader: $Name already present and verified"
    } elseif ($DryRun) {
        Write-Output "dry run, would download $Url to $target and verify SHA-512"
    } else {
        New-Item -ItemType Directory -Force -Path $shaderDir | Out-Null
        $tmp = Join-Path $shaderDir "$Name.download"
        try {
            Invoke-WebRequest -Uri $Url -OutFile $tmp -UseBasicParsing
            $actual = (Get-FileHash -LiteralPath $tmp -Algorithm SHA512).Hash.ToLowerInvariant()
            if ($actual -ne $Sha512) {
                throw "shader download hash mismatch: expected $Sha512, got $actual"
            }
            Move-Item -LiteralPath $tmp -Destination $target -Force
            Write-Output "shader: downloaded $Name"
        } finally {
            if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
        }
    }

    $lines = if (Test-Path -LiteralPath $irisFile) { @(Get-Content -LiteralPath $irisFile) } else { @() }
    $wanted = [ordered]@{ 'shaderPack' = $Name; 'enableShaders' = 'false' }
    $seen = @{}
    $updated = foreach ($line in $lines) {
        if ($line -match '^(shaderPack|enableShaders)=') {
            $key = $Matches[1]
            $seen[$key] = $true
            "$key=$($wanted[$key])"
        } else {
            $line
        }
    }
    foreach ($key in $wanted.Keys) {
        if (-not $seen.ContainsKey($key)) { $updated += "$key=$($wanted[$key])" }
    }

    if ($DryRun) {
        Write-Output "dry run, would set shaderPack=$Name and enableShaders=false in $irisFile"
        return
    }

    $configDir = Split-Path -Parent $irisFile
    if (-not (Test-Path -LiteralPath $configDir)) { New-Item -ItemType Directory -Force -Path $configDir | Out-Null }
    Set-Content -LiteralPath $irisFile -Value $updated -Encoding UTF8
    Write-Output "shader: selected $Name in iris.properties"
}

# The default path carries the pack name from before the rename, so fall back to the
# one packwiz-managed Prism instance when -InstancePath was not given.
if (-not $PSBoundParameters.ContainsKey('InstancePath') -and -not (Test-Path -LiteralPath $gameDir)) {
    $instancesRoot = Join-Path $env:APPDATA 'PrismLauncher\instances'
    $candidates = @(Get-ChildItem -LiteralPath $instancesRoot -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'minecraft\packwiz.json') })
    if ($candidates.Count -eq 1) {
        $InstancePath = $candidates[0].FullName
        $gameDir = Join-Path $InstancePath 'minecraft'
        Write-Output "default instance is gone, syncing $InstancePath"
    }
}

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
    Install-Shader -GameDir $gameDir -Name $shaderName -Url $shaderUrl -Sha512 $shaderSha512 -DryRun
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

Install-Shader -GameDir $gameDir -Name $shaderName -Url $shaderUrl -Sha512 $shaderSha512
