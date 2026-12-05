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

Get-Tool -Name 'packwiz.exe' -Url 'https://nightly.link/packwiz/packwiz/workflows/go/main/Windows%2064-bit.zip' -ZipEntry 'packwiz.exe'
Get-Jar -Name 'packwiz-installer-bootstrap.jar' -Url 'https://github.com/packwiz/packwiz-installer-bootstrap/releases/latest/download/packwiz-installer-bootstrap.jar'
