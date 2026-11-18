#Requires -Version 7.3
[CmdletBinding()]
param(
    [ValidateSet('install', 'status')][string]$Action = 'status',
    [string]$ConfigDirectory = (Join-Path $(if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }) 'opencode'),
    [switch]$DryRun,
    [Alias('-force')][switch]$Force,
    [Parameter(ValueFromRemainingArguments)][string[]]$ExtraArguments
)
$ErrorActionPreference = 'Stop'
foreach ($argument in $ExtraArguments) {
    if ($argument -ine '--force') { throw "Unknown argument: $argument" }
    $Force = $true
}

$sourceDirectory = Join-Path (Split-Path $PSScriptRoot -Parent) 'config/ai/opencode'
$destinationDirectory = [IO.Path]::GetFullPath($ConfigDirectory)
$files = 'dotfiles.config.json', 'personal-instructions.md', 'cli.json'
$pending = [System.Collections.Generic.List[object]]::new()
foreach ($file in $files) {
    $source = Join-Path $sourceDirectory $file
    $destination = Join-Path $destinationDirectory $file
    $item = Get-Item -LiteralPath $destination -Force -ErrorAction SilentlyContinue
    $correctLink = $item.LinkType -eq 'SymbolicLink' -and
        [IO.Path]::GetFullPath($item.Target, $destinationDirectory) -ieq $source -and
        (Test-Path -LiteralPath $source -PathType Leaf)
    if ($correctLink) {
        Write-Output "OK $destination -> $source"
        continue
    }
    if ($Action -eq 'status') { throw "MISSING/CHANGED $destination" }
    if ($item -and -not $Force) {
        Write-Output "SKIP existing target: $destination (use -Force to update)"
        continue
    }
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw 'OpenCode settings missing. Run git submodule update --init --recursive.'
    }
    if ($destination -ieq $source -or $item.PSIsContainer -or
        ($item.LinkType -and $item.LinkType -ne 'SymbolicLink' -and $item.LinkType -ne 'HardLink')) {
        throw "OpenCode destination needs manual review: $destination"
    }
    $pending.Add([pscustomobject]@{ Source = $source; Destination = $destination; Existing = $null -ne $item })
}
if (-not $pending) { return }

$cursor = $destinationDirectory
while ($cursor) {
    $item = Get-Item -LiteralPath $cursor -Force -ErrorAction SilentlyContinue
    if ($item -and (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
        throw "OpenCode configuration directory needs manual review: $cursor"
    }
    $cursor = Split-Path $cursor -Parent
}
if (-not $DryRun) { New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null }
foreach ($link in $pending) {
    Write-Output "Install OpenCode symlink: $($link.Destination) -> $($link.Source)"
    if ($DryRun) { continue }
    if ($link.Existing) { Remove-Item -LiteralPath $link.Destination -Force }
    New-Item -ItemType SymbolicLink -Path $link.Destination -Target $link.Source | Out-Null
}
