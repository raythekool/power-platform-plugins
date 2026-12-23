#Requires -Version 7.0
<#
.SYNOPSIS
    Deterministic health check of an LLM Wiki (no LLM tokens needed).
.DESCRIPTION
    Checks minimal front matter (type, updated), relative links, legacy [[wiki links]],
    links pointing outside the wiki, orphans, index.md coverage, requirement traceability (TRC001)
    and likely secrets (SEC001). Emits JSON on stdout. Exit code 1 when at least one error is found.
.PARAMETER WikiPath
    Path to the wiki folder (e.g. wiki/).
.PARAMETER Today
    Reference date (yyyy-MM-dd). Defaults to the current date.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$WikiPath,
    [string]$Today = (Get-Date -Format 'yyyy-MM-dd')
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/LlmWiki.Common.ps1"

# long form: an 8.3 short path (e.g. %TEMP%) would not match the page paths returned by Get-ChildItem
$WikiPath = (Get-Item -LiteralPath $WikiPath).FullName.TrimEnd('\', '/')
$hubFiles = @('index.md', 'overview.md', 'log.md')
$hubTypes = @('index', 'overview', 'log')

$issues = [System.Collections.Generic.List[object]]::new()
function Add-Issue([string]$Severity, [string]$Rule, [string]$File, [int]$Line, [string]$Message) {
    $issues.Add([pscustomobject]@{ severity = $Severity; rule = $Rule; file = $File; line = $Line; message = $Message })
}

$secretPatterns = @(
    '(?i)\b(password|passwd|pwd|client_secret|clientsecret|secret|accountkey|sharedaccesskey)\b\s*[:=]\s*["'']?[^\s"''<>]{8,}',
    '\bghp_[A-Za-z0-9]{36}\b',
    '\bgithub_pat_[A-Za-z0-9_]{40,}\b',
    '-----BEGIN [A-Z ]*PRIVATE KEY-----',
    '\bAKIA[0-9A-Z]{16}\b'
)

$pages = @(Get-MarkdownPages $WikiPath -Exclude @('lint-*.md'))
$pageInfo = @{}
$incoming = @{}
$requirements = @{}
$codeImplements = @{}

foreach ($file in $pages) {
    $rel = Get-RelativePath $WikiPath $file.FullName
    $text = Read-Utf8Text $file.FullName
    $fm = Split-Frontmatter $text
    $data = $fm.Data
    $info = [pscustomobject]@{ Rel = $rel; Full = $file.FullName; Data = $data; Body = $fm.Body; Offset = $fm.BodyLineOffset }
    $pageInfo[$file.FullName.ToLowerInvariant()] = $info
    if (-not $incoming.ContainsKey($file.FullName.ToLowerInvariant())) { $incoming[$file.FullName.ToLowerInvariant()] = 0 }

    if ($null -eq $data) {
        Add-Issue 'error' 'FM001' $rel 1 'Missing YAML front matter.'
    }
    else {
        $type = Get-FmValue $data 'type'
        if (-not $type) { Add-Issue 'error' 'FM002' $rel 1 "Front matter has no 'type'." }
        if ($type -notin $hubTypes) {
            $updated = Get-FmValue $data 'updated'
            if (-not $updated) { Add-Issue 'warning' 'FM003' $rel 1 "Front matter has no 'updated' date." }
            else {
                $d = [datetime]::MinValue
                if (-not [datetime]::TryParseExact([string]$updated, 'yyyy-MM-dd', $null, 'None', [ref]$d)) {
                    Add-Issue 'warning' 'FM003' $rel 1 "'updated' is not a yyyy-MM-dd date: $updated"
                }
            }
        }
        if ($type -eq 'requirement') {
            $reqId = Get-FmValue $data 'req_id'
            if ($reqId) { $requirements[$reqId] = $info }
        }
        if ($type -in @('code', 'design')) {
            $impl = @(Get-FmList $data 'implements')
            if ($impl.Count -gt 0) { $codeImplements[$rel] = $impl }
        }
    }

    foreach ($wl in (Get-WikiLinks $fm.Body)) {
        if ($wl.Inner.Contains('|')) { Add-Issue 'error' 'LNK002' $rel ($wl.Line + $fm.BodyLineOffset) "Pipe-alias wiki link [[$($wl.Inner)]] breaks on publish; use a Markdown link." }
        else { Add-Issue 'warning' 'LNK002' $rel ($wl.Line + $fm.BodyLineOffset) "Legacy wiki link [[$($wl.Inner)]]; use a relative Markdown link." }
    }

    foreach ($pattern in $secretPatterns) {
        foreach ($sm in [regex]::Matches($text, $pattern)) {
            Add-Issue 'error' 'SEC001' $rel (Get-LineNumber $text $sm.Index) 'Possible secret or credential in page content.'
        }
    }
}

# Links: existence + incoming counts
foreach ($info in $pageInfo.Values) {
    foreach ($link in (Get-LocalLinks $info.Body)) {
        $resolved = Resolve-LinkPath $info.Full $link.Path
        $line = $link.Line + $info.Offset
        if (-not (Test-Path -LiteralPath $resolved)) {
            Add-Issue 'error' 'LNK001' $info.Rel $line "Broken link: $($link.Target)"
            continue
        }
        if (-not (Test-PathUnder $resolved $WikiPath)) {
            Add-Issue 'warning' 'LNK003' $info.Rel $line "Link points outside wiki/ and will not resolve once published: $($link.Target)"
            continue
        }
        $key = $resolved.ToLowerInvariant()
        if ($key -ne $info.Full.ToLowerInvariant() -and $incoming.ContainsKey($key)) { $incoming[$key]++ }
    }
}

$indexFull = (Join-Path $WikiPath 'index.md').ToLowerInvariant()
$indexTargets = @{}
if ($pageInfo.ContainsKey($indexFull)) {
    foreach ($link in (Get-LocalLinks $pageInfo[$indexFull].Body)) {
        $indexTargets[(Resolve-LinkPath $pageInfo[$indexFull].Full $link.Path).ToLowerInvariant()] = $true
    }
}
else { Add-Issue 'error' 'IDX000' 'index.md' 0 'wiki/index.md is missing.' }

foreach ($info in $pageInfo.Values) {
    $isRootHub = ((Split-Path -Parent $info.Full) -eq $WikiPath) -and ((Split-Path -Leaf $info.Full) -in $hubFiles)
    if ($isRootHub) { continue }
    $key = $info.Full.ToLowerInvariant()
    if ($incoming[$key] -eq 0) { Add-Issue 'warning' 'ORP001' $info.Rel 0 'Orphan page: no incoming links.' }
    if (-not $indexTargets.ContainsKey($key)) { Add-Issue 'warning' 'IDX001' $info.Rel 0 'Page is not listed in index.md.' }
}

# Traceability: verify declared implements targets exist
$implemented = @{}
foreach ($entry in $codeImplements.GetEnumerator()) {
    foreach ($req in $entry.Value) {
        if (-not $requirements.ContainsKey($req)) { Add-Issue 'error' 'TRC001' $entry.Key 1 "'implements' references unknown requirement '$req'." }
        else { $implemented[$req] = $true }
    }
}

$sorted = @($issues | Sort-Object @{ e = { @('error', 'warning').IndexOf($_.severity) } }, file, line)
$result = [ordered]@{
    wiki         = $WikiPath
    date         = $Today
    pages        = $pages.Count
    errors       = @($sorted | Where-Object severity -eq 'error').Count
    warnings     = @($sorted | Where-Object severity -eq 'warning').Count
    requirements = [ordered]@{ total = $requirements.Count; withImplementation = $implemented.Count }
    issues       = $sorted
}

$result | ConvertTo-Json -Depth 6
if ($result.errors -gt 0) { exit 1 } else { exit 0 }
