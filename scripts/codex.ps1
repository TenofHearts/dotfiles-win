[CmdletBinding()]
param(
    [ValidateSet('install', 'status')][string]$Action = 'status',
    [string]$ConfigPath = (Join-Path $(if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }) 'dotfiles.config.toml'),
    [switch]$DryRun,
    [Alias('-force')][switch]$Force,
    [Parameter(ValueFromRemainingArguments)][string[]]$ExtraArguments
)
$ErrorActionPreference = 'Stop'
foreach ($argument in $ExtraArguments) {
    if ($argument -ine '--force') { throw "Unknown argument: $argument" }
    $Force = $true
}
$sourceDirectory = [IO.Path]::GetFullPath((Join-Path (Split-Path $PSScriptRoot -Parent) 'config/ai/codex'))
$links = @(
    [pscustomobject]@{
        Source = Join-Path $sourceDirectory 'dotfiles.config.toml'
        Destination = [IO.Path]::GetFullPath($ConfigPath)
    },
    [pscustomobject]@{
        Source = Join-Path $sourceDirectory 'cx.py'
        Destination = $null
    }
)
# CODEX_HOME (and ~/.codex) may itself be a deliberate directory junction.
$codexHomePath = [IO.Path]::GetFullPath($(if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }))
if ((Split-Path $links[0].Destination -Parent) -ieq $codexHomePath) {
    $homeItem = Get-Item -LiteralPath $codexHomePath -Force -ErrorAction SilentlyContinue
    if ($homeItem -and $homeItem.PSIsContainer -and $homeItem.LinkType) {
        $resolvedHome = $homeItem.ResolveLinkTarget($true).FullName
        $links[0].Destination = Join-Path $resolvedHome (Split-Path $links[0].Destination -Leaf)
    }
}
$links[1].Destination = Join-Path (Split-Path $links[0].Destination -Parent) 'cx.py'

if ($Action -ne 'status' -and -not $Force -and
    (Get-Item -LiteralPath $links[0].Destination -Force -ErrorAction SilentlyContinue)) {
    Write-Output "SKIP existing target: $($links[0].Destination) (use -Force to update)"
    return
}

function Test-CodexLink {
    param([string]$Path, [string]$Target)
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    $item -and $item.LinkType -eq 'SymbolicLink' -and
        [IO.Path]::GetFullPath([string]$item.Target).TrimEnd('\') -ieq $Target.TrimEnd('\')
}

if ($Action -eq 'status') {
    $invalid = @()
    foreach ($link in $links) {
        if (Test-CodexLink $link.Destination $link.Source) {
            Write-Output "OK $($link.Destination) -> $($link.Source)"
        } else {
            $invalid += $link
        }
    }
    if ($invalid.Count) {
        throw "MISSING/CHANGED $($invalid.Destination -join ', ')"
    }
    return
}

foreach ($link in $links) {
    if (-not (Test-Path -LiteralPath $link.Source -PathType Leaf)) {
        throw 'AI configuration submodule missing. Run git submodule update --init --recursive.'
    }
}

$pending = @()
foreach ($link in $links) {
    if (Test-CodexLink $link.Destination $link.Source) { continue }
    if (-not $Force -and (Get-Item -LiteralPath $link.Destination -Force -ErrorAction SilentlyContinue)) {
        Write-Output "SKIP existing target: $($link.Destination) (use -Force to update)"
        continue
    }
    if ($link.Destination -ieq $link.Source -or $link.Source.StartsWith($link.Destination.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Codex destination must not contain the configuration source.'
    }
    $cursor = $link.Destination
    while ($cursor) {
        $item = Get-Item -LiteralPath $cursor -Force -ErrorAction SilentlyContinue
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
            -not ($cursor -ieq $link.Destination -and $item.LinkType -eq 'SymbolicLink' -and -not $item.PSIsContainer)) {
            throw "Linked path needs manual review: $cursor"
        }
        $cursor = Split-Path $cursor -Parent
    }
    if ((Test-Path -LiteralPath $link.Destination) -and -not (Test-Path -LiteralPath $link.Destination -PathType Leaf)) {
        throw 'Codex destination is not a file.'
    }
    $pending += $link
}

foreach ($link in $pending) {
    Write-Output "Install Codex symlink: $($link.Destination) -> $($link.Source)"
}
if ($DryRun) { return }
foreach ($link in $pending) {
    if (Get-Item -LiteralPath $link.Destination -Force -ErrorAction SilentlyContinue) {
        Remove-Item -LiteralPath $link.Destination -Force
    }
    New-Item -ItemType Directory -Path (Split-Path $link.Destination -Parent) -Force | Out-Null
    New-Item -ItemType SymbolicLink -Path $link.Destination -Target $link.Source | Out-Null
}
