[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$toolsDir = Join-Path $root 'tools'
if (-not (Test-Path -LiteralPath $toolsDir)) {
    New-Item -ItemType Directory -Path $toolsDir | Out-Null
    Write-Output "+ created $toolsDir"
}

function Get-Tool {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Url,
        [Parameter(Mandatory)][string]$ZipEntry
    )

    $target = Join-Path $toolsDir $Name
    if (Test-Path -LiteralPath $target) {
        Write-Output "= unchanged $target"
        return
    }

    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("sighmonk-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp | Out-Null
    try {
        $zip = Join-Path $tmp 'download.zip'
        Invoke-WebRequest -Uri $Url -OutFile $zip -UseBasicParsing
        Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
        $exe = Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter $ZipEntry | Select-Object -First 1
        if (-not $exe) { throw "Archive from $Url did not contain $ZipEntry" }
        Move-Item -LiteralPath $exe.FullName -Destination $target
        Write-Output "+ created $target"
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function Get-Jar {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Url
    )

    $target = Join-Path $toolsDir $Name
    if (Test-Path -LiteralPath $target) {
        Write-Output "= unchanged $target"
        return
    }
    Invoke-WebRequest -Uri $Url -OutFile $target -UseBasicParsing
    Write-Output "+ created $target"
}

function Get-PackwizFromSource {
    # nightly.link mirrors the packwiz CI artifact but has no SLA; when it is
    # down, build the same binary from the module proxy instead.
    $go = Get-Command go -ErrorAction SilentlyContinue
    if (-not $go) {
        throw 'packwiz download failed and the Go toolchain is not on PATH'
    }

    $previousGoBin = $env:GOBIN
    try {
        $env:GOBIN = $toolsDir
        Write-Output "! nightly.link failed, building packwiz with go install"
        & $go.Source install 'github.com/packwiz/packwiz@latest'
        if ($LASTEXITCODE -ne 0) { throw "go install exited with $LASTEXITCODE" }
    } finally {
        $env:GOBIN = $previousGoBin
    }

    $target = Join-Path $toolsDir 'packwiz.exe'
    if (-not (Test-Path -LiteralPath $target)) {
        throw "go install did not produce $target"
    }
    Write-Output "+ created $target"
}

$packwizTarget = Join-Path $toolsDir 'packwiz.exe'
if (Test-Path -LiteralPath $packwizTarget) {
    Write-Output "= unchanged $packwizTarget"
} else {
    $downloaded = $false
    foreach ($attempt in 1..3) {
        try {
            Get-Tool -Name 'packwiz.exe' -Url 'https://nightly.link/packwiz/packwiz/workflows/go/main/Windows%2064-bit.zip' -ZipEntry 'packwiz.exe'
            $downloaded = $true
            break
        } catch {
            Write-Output "! packwiz download attempt $attempt failed: $($_.Exception.Message)"
            if ($attempt -lt 3) { Start-Sleep -Seconds (5 * $attempt) }
        }
    }
    if (-not $downloaded) {
        Get-PackwizFromSource
    }
}
Get-Jar -Name 'packwiz-installer-bootstrap.jar' -Url 'https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar'
