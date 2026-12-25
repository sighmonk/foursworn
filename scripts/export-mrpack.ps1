[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Output,
    [ValidateSet('client', 'server')][string]$Side = 'client',
    [string]$Version
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

if ($Version -and $Version -notmatch '^\d+\.\d+\.\d+$') { throw "invalid version: $Version" }

$root = Split-Path -Parent $PSScriptRoot
$packwiz = Join-Path $root 'tools\packwiz.exe'
if (-not (Test-Path -LiteralPath $packwiz)) { throw 'run scripts/get-tools.ps1 first' }

$full = Join-Path ([IO.Path]::GetTempPath()) ('sighmonk-' + [Guid]::NewGuid().ToString('N') + '.mrpack')
try {
    & $packwiz modrinth export -o $full
    if ($LASTEXITCODE -ne 0) { throw 'packwiz modrinth export failed' }

    $source = [IO.Compression.ZipFile]::OpenRead($full)
    try {
        $indexEntry = $source.Entries | Where-Object { $_.FullName -eq 'modrinth.index.json' }
        $reader = [IO.StreamReader]::new($indexEntry.Open())
        $index = $reader.ReadToEnd() | ConvertFrom-Json
        $reader.Dispose()

        $excluded = @($index.files |
            Where-Object { $_.env.$Side -eq 'unsupported' } |
            ForEach-Object { $_.path })
        $index.files = @($index.files | Where-Object { $_.env.$Side -ne 'unsupported' })

        if ($Version) {
            if (-not ($source.Entries | Where-Object { $_.FullName -eq 'overrides/config/fancymenu/assets/version.txt' })) {
                throw 'export has no overrides/config/fancymenu/assets/version.txt to stamp'
            }
            $index.versionId = $Version
        }

        $destinationPath = if ([IO.Path]::IsPathRooted($Output)) { $Output } else { Join-Path $root $Output }
        if (Test-Path -LiteralPath $destinationPath) { Remove-Item -LiteralPath $destinationPath -Force }
        $destination = [IO.Compression.ZipFile]::Open($destinationPath, 'Create')
        try {
            $entry = $destination.CreateEntry('modrinth.index.json')
            $writer = [IO.StreamWriter]::new($entry.Open())
            $writer.Write(($index | ConvertTo-Json -Depth 10 -Compress))
            $writer.Dispose()

            foreach ($entrySource in $source.Entries) {
                if ($entrySource.FullName -eq 'modrinth.index.json') { continue }
                $relative = $entrySource.FullName -replace '^overrides/', ''
                if ($excluded -contains $relative) { continue }

                $entryTarget = $destination.CreateEntry($entrySource.FullName)
                if ($Version -and $entrySource.FullName -eq 'overrides/config/fancymenu/assets/version.txt') {
                    $writer = [IO.StreamWriter]::new($entryTarget.Open(), [Text.UTF8Encoding]::new($false))
                    try { $writer.Write("$Version`n") } finally { $writer.Dispose() }
                    continue
                }

                $sourceStream = $entrySource.Open()
                $targetStream = $entryTarget.Open()
                try { $sourceStream.CopyTo($targetStream) } finally { $targetStream.Dispose(); $sourceStream.Dispose() }
            }
        } finally { $destination.Dispose() }
    } finally { $source.Dispose() }

    Write-Output "wrote $destinationPath ($Side, $($index.files.Count) files)"
} finally {
    Remove-Item -LiteralPath $full -Force -ErrorAction SilentlyContinue
}
