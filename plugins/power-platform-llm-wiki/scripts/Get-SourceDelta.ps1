#Requires -Version 7.0
<#
.SYNOPSIS
    Repo-first incremental change detection for documentation sources (SHA-256 manifest, no raw/ folder needed).
.DESCRIPTION
    Scans configured folders, files or globs anywhere in the repository, compares SHA-256 hashes with
    wiki/.state.json and returns JSON:
      new              new readable text sources (.md, .txt)
      changed          modified readable text sources (.md, .txt)
      needsConversion  new or modified Office/PDF documents (.docx, .pptx, .xlsx, .pdf) to convert on the fly
      deleted          tracked files that no longer exist on disk
    The state file is only updated with -MarkProcessed (after updating the wiki) or -Baseline.
.PARAMETER RepoRoot
    Root folder of the repository.
.PARAMETER Paths
    Folders, files or globs relative to RepoRoot (e.g. docs/**, meetings, specs/fdd.docx).
.PARAMETER Exclude
    Globs to skip (default: wiki/**, .git/**, node_modules/**, bin/**, obj/**, dist/**).
.PARAMETER StatePath
    State manifest path. Default: <RepoRoot>/wiki/.state.json
.PARAMETER MarkProcessed
    Relative paths (from RepoRoot) to record as processed.
.PARAMETER Baseline
    Record every currently matched file as processed without updating the wiki.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [string[]]$Paths = @(),
    [string[]]$Exclude = @('wiki/**', '.git/**', 'node_modules/**', 'bin/**', 'obj/**', 'dist/**'),
    [string]$StatePath,
    [string[]]$MarkProcessed = @(),
    [switch]$Baseline
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/LlmWiki.Common.ps1"

$RepoRoot = (Get-Item -LiteralPath $RepoRoot).FullName.TrimEnd('\', '/')
if (-not $StatePath) { $StatePath = Join-Path $RepoRoot 'wiki/.state.json' }
$readable = @('.md', '.txt')
$convertible = @('.docx', '.pptx', '.xlsx', '.pdf')
$skipDirs = @('.git', 'node_modules', 'bin', 'obj', 'dist', '.cache', '.vs')

$state = @{ version = 1; files = @{} }
if (Test-Path -LiteralPath $StatePath) {
    $loaded = Read-Utf8Text $StatePath | ConvertFrom-Json -AsHashtable
    if ($loaded.files) { $state.files = $loaded.files }
}

function Get-RepoFiles([string]$Root) {
    $stack = [System.Collections.Generic.Stack[string]]::new()
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        foreach ($d in [System.IO.Directory]::EnumerateDirectories($dir)) {
            if ((Split-Path -Leaf $d) -notin $skipDirs) { $stack.Push($d) }
        }
        foreach ($f in [System.IO.Directory]::EnumerateFiles($dir)) { [System.IO.FileInfo]::new($f) }
    }
}

$current = @{}
if ($Paths.Count -gt 0) {
    foreach ($f in (Get-RepoFiles $RepoRoot)) {
        if ($f.Name -in @('.placeholder', '.gitkeep')) { continue }
        $ext = $f.Extension.ToLowerInvariant()
        if ($ext -notin ($readable + $convertible)) { continue }
        $rel = Get-RelativePath $RepoRoot $f.FullName
        if (Test-GlobMatch $rel $Exclude) { continue }
        if (-not (Test-GlobMatch $rel $Paths)) { continue }
        $current[$rel] = [pscustomobject]@{
            Rel  = $rel
            Full = $f.FullName
            Ext  = $ext
            Size = $f.Length
            Hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
        }
    }
}

$now = (Get-Date).ToUniversalTime().ToString('o')
if ($Baseline -or $MarkProcessed.Count -gt 0) {
    if ($Baseline) {
        foreach ($rel in $current.Keys) {
            $state.files[$rel] = @{ sha256 = $current[$rel].Hash; processedAt = $now }
        }
        foreach ($rel in @($state.files.Keys)) {
            if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot $rel) -PathType Leaf)) { $state.files.Remove($rel) }
        }
    }
    else {
        foreach ($p in $MarkProcessed) {
            $norm = $p.Replace('\', '/').TrimStart('./')
            $full = Join-Path $RepoRoot $norm
            if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { Write-Warning "Not found under repo root: $p"; continue }
            $hash = if ($current.ContainsKey($norm)) { $current[$norm].Hash } else { (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash }
            $state.files[$norm] = @{ sha256 = $hash; processedAt = $now }
        }
    }
    Write-Utf8Text $StatePath ($state | ConvertTo-Json -Depth 5)
}

$new = @(); $changed = @(); $needsConversion = @(); $bytes = 0
foreach ($c in ($current.Values | Sort-Object Rel)) {
    $tracked = $state.files[$c.Rel]
    $isChanged = $tracked -and $tracked.sha256 -ne $c.Hash
    if ($c.Ext -in $readable) {
        if (-not $tracked) { $new += $c.Rel; $bytes += $c.Size }
        elseif ($isChanged) { $changed += $c.Rel; $bytes += $c.Size }
    }
    elseif ($c.Ext -in $convertible) {
        if (-not $tracked -or $isChanged) { $needsConversion += $c.Rel; $bytes += $c.Size }
    }
}

$deleted = @($state.files.Keys | Where-Object {
        -not (Test-Path -LiteralPath (Join-Path $RepoRoot $_) -PathType Leaf)
    } | Sort-Object)

[ordered]@{
    repoRoot        = $RepoRoot
    statePath       = $StatePath
    new             = $new
    changed         = $changed
    needsConversion = $needsConversion
    deleted         = $deleted
    unchanged       = ($current.Count - $new.Count - $changed.Count - $needsConversion.Count)
    pendingKB       = [math]::Round($bytes / 1KB, 1)
} | ConvertTo-Json -Depth 4
