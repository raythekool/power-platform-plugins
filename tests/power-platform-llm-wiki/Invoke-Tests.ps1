#Requires -Version 7.0
<#
.SYNOPSIS
    Regression tests for the deterministic LLM Wiki scripts, run against tests/fixtures.
    Exit code 0 when every assertion passes.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$repoRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$scripts = Join-Path $repoRoot 'plugins/power-platform-llm-wiki/scripts'
$fixtures = Join-Path $PSScriptRoot 'fixtures'
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("llm-wiki-tests-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null

$script:failures = 0
$script:passes = 0
function Assert([bool]$Condition, [string]$Message) {
    if ($Condition) { $script:passes++; Write-Host "  PASS $Message" }
    else { $script:failures++; Write-Host "  FAIL $Message" -ForegroundColor Red }
}
function Invoke-Json([string]$Script, [hashtable]$Params) {
    $out = & (Join-Path $scripts $Script) @Params
    $code = $LASTEXITCODE
    return @{ Json = (($out -join "`n") | ConvertFrom-Json -Depth 20); Exit = $code }
}

try {
    $repo = Join-Path $work 'project'
    Copy-Item -Path (Join-Path $fixtures 'repo') -Destination $repo -Recurse
    $wiki = Join-Path $repo 'wiki'
    Copy-Item -Path (Join-Path $fixtures 'wiki') -Destination $wiki -Recurse

    Write-Host 'Test-WikiLint (clean fixture)'
    $r = Invoke-Json 'Test-WikiLint.ps1' @{ WikiPath = $wiki; Today = '2026-10-01' }
    $rules = @($r.Json.issues | ForEach-Object rule)
    Assert ($r.Exit -eq 0) 'exit code 0 when no errors'
    Assert ($r.Json.errors -eq 0) "no errors (got $($r.Json.errors): $(($r.Json.issues | Where-Object severity -eq 'error' | ForEach-Object { "$($_.rule) $($_.file) $($_.message)" }) -join '; '))"
    Assert ($rules -contains 'LNK003') 'link outside wiki detected'
    Assert ($r.Json.requirements.total -eq 2 -and $r.Json.requirements.withImplementation -eq 1) 'traceability counts'

    Write-Host 'Test-WikiLint (broken copy)'
    $broken = Join-Path $wiki 'code/plugins.md'
    Add-Content -LiteralPath $broken -Value "`nSee [missing](../nowhere.md) and [[old|alias]].`n`nclient_secret = abcdefgh12345678`n"
    $badReq = Join-Path $wiki 'code/fno-credit.md'
    (Get-Content -LiteralPath $badReq -Raw) -replace 'REQ-SAL-001', 'REQ-NOPE-999' | Set-Content -LiteralPath $badReq -NoNewline
    $r = Invoke-Json 'Test-WikiLint.ps1' @{ WikiPath = $wiki; Today = '2026-10-01' }
    $rules = @($r.Json.issues | ForEach-Object rule)
    Assert ($r.Exit -eq 1) 'exit code 1 on errors'
    Assert ($rules -contains 'LNK001') 'broken link detected'
    Assert (@($r.Json.issues | Where-Object { $_.rule -eq 'LNK002' -and $_.severity -eq 'error' }).Count -eq 1) 'pipe-alias wiki link is an error'
    Assert ($rules -contains 'SEC001') 'secret detected'
    Assert ($rules -contains 'TRC001') 'unknown implements target detected'
    Remove-Item -Recurse -Force $wiki
    Copy-Item -Path (Join-Path $fixtures 'wiki') -Destination $wiki -Recurse

    Write-Host 'Get-SourceDelta (repo-first, no raw/)'
    $state = Join-Path $wiki '.state.json'
    $r = Invoke-Json 'Get-SourceDelta.ps1' @{ RepoRoot = $repo; Paths = @('docs/**'); StatePath = $state }
    Assert (@($r.Json.new) -contains 'docs/meetings/kickoff.md') 'new markdown source detected directly in repo docs/'
    Assert (@($r.Json.needsConversion) -contains 'docs/analysis/fdd-sales.docx') 'docx source flagged for on-the-fly conversion'
    Assert (@($r.Json.new | Where-Object { $_ -like 'wiki/*' }).Count -eq 0) 'wiki/ pages excluded from doc scan'
    $r = Invoke-Json 'Get-SourceDelta.ps1' @{ RepoRoot = $repo; Paths = @('docs/**'); StatePath = $state; MarkProcessed = @('docs/meetings/kickoff.md', 'docs/analysis/fdd-sales.docx') }
    Assert (@($r.Json.new).Count -eq 0 -and @($r.Json.needsConversion).Count -eq 0) 'processed md and docx marked without creating sibling .md'
    Assert (Test-Path -LiteralPath $state) 'state manifest written'
    Add-Content -LiteralPath (Join-Path $repo 'docs/meetings/kickoff.md') -Value 'Edited.'
    $r = Invoke-Json 'Get-SourceDelta.ps1' @{ RepoRoot = $repo; Paths = @('docs/**'); StatePath = $state }
    Assert (@($r.Json.changed) -contains 'docs/meetings/kickoff.md') 'edited repo doc reported as changed'
    $r = Invoke-Json 'Get-SourceDelta.ps1' @{ RepoRoot = $repo; Paths = @('docs/**'); StatePath = $state; Baseline = $true }
    Assert ((@($r.Json.new).Count + @($r.Json.changed).Count + @($r.Json.needsConversion).Count) -eq 0) 'baseline marks everything processed'
    Remove-Item -LiteralPath (Join-Path $repo 'docs/meetings/kickoff.md')
    $r = Invoke-Json 'Get-SourceDelta.ps1' @{ RepoRoot = $repo; Paths = @('docs/**'); StatePath = $state }
    Assert (@($r.Json.deleted) -contains 'docs/meetings/kickoff.md') 'deleted repo doc detected'

    Write-Host 'Get-CodeInventory'
    $out = Join-Path $work 'inventory.json'
    $r = Invoke-Json 'Get-CodeInventory.ps1' @{ Path = (Join-Path $fixtures 'repo'); OutFile = $out }
    $inv = Get-Content -LiteralPath $out -Raw | ConvertFrom-Json -Depth 20
    Assert ($inv.components.dataversePlugins[0].class -eq 'CreditCheckPlugin') 'plugin class found'
    Assert ($inv.components.workflowActivities[0].class -eq 'RecalculateActivity') 'workflow activity found'
    Assert ($inv.components.pcfControls[0].constructor -eq 'CreditBadge' -and $inv.components.pcfControls[0].controlType -eq 'virtual') 'PCF control parsed'
    Assert ($inv.components.solutions[0].uniqueName -eq 'ContosoSales' -and $inv.components.solutions[0].prefix -eq 'cts') 'solution parsed'
    Assert ($inv.components.flows[0].name -eq 'NotifyCreditBlocked-0000') 'flow found'
    Assert ($inv.components.pipelines[0].kind -eq 'azure-pipelines') 'pipeline found'
    Assert ($inv.fno.models[0].name -eq 'ContosoExt' -and @($inv.fno.models[0].references) -contains 'ApplicationSuite') 'F&O model descriptor parsed'
    $table = $inv.fno.objects.AxTable[0]
    Assert ($table.name -eq 'ContosoCreditLimit' -and $table.fields.Count -eq 2 -and $table.relations[0].relatedTable -eq 'CustTable') 'AxTable fields and relations'
    $cls = $inv.fno.objects.AxClass[0]
    Assert ($cls.extensionOf -eq 'SalesFormLetter' -and $cls.methods[0].callsNext) 'Chain of Command extension detected'
    Assert ($inv.fno.objects.AxTableExtension[0].extends -eq 'CustTable') 'table extension base detected'
    $ent = $inv.fno.objects.AxDataEntityView[0]
    Assert ($ent.publicEntityName -eq 'ContosoCreditLimit' -and @($ent.tables) -contains 'ContosoCreditLimit') 'data entity parsed'

    Write-Host 'Get-CodeInventory (Include / Exclude globs)'
    $fnoOnly = Invoke-Json 'Get-CodeInventory.ps1' @{ Path = (Join-Path $fixtures 'repo'); Include = @('Metadata/ContosoExt/**') }
    Assert ($fnoOnly.Json.fno.models.Count -eq 1 -and $fnoOnly.Json.components.dataversePlugins.Count -eq 0) 'Include glob isolates F&O package'
    $noPlugins = Invoke-Json 'Get-CodeInventory.ps1' @{ Path = (Join-Path $fixtures 'repo'); Exclude = @('src/Plugins/**') }
    Assert ($noPlugins.Json.components.dataversePlugins.Count -eq 0 -and $noPlugins.Json.components.pcfControls.Count -eq 1) 'Exclude glob skips excluded folder'

    Write-Host 'Export-Wiki azure-devops'
    $ado = Join-Path $work 'ado'
    $r = Invoke-Json 'Export-Wiki.ps1' @{ WikiPath = $wiki; OutPath = $ado; Target = 'azure-devops'; ProjectName = 'Contoso' }
    Assert ($r.Json.pages -eq 8) "8 pages exported (got $($r.Json.pages))"
    Assert (@($r.Json.warnings).Count -eq 0) "no export warnings ($(@($r.Json.warnings) -join '; '))"
    $rootOrder = Get-Content -LiteralPath (Join-Path $ado '.order')
    Assert ($rootOrder[0] -eq 'Home' -and $rootOrder[1] -eq 'Overview') 'root .order starts with Home, Overview'
    $req = Join-Path $ado 'Requirements/REQ%2DSAL%2D001-Credit-check.md'
    Assert (Test-Path -LiteralPath $req) 'hyphens encoded as %2D and spaces as - in file names'
    Assert (Test-Path -LiteralPath (Join-Path $ado 'Requirements.md')) 'generated hub page for folder without index'
    $plugins = Get-Content -LiteralPath (Join-Path $ado 'Code/Plugins.md') -Raw
    Assert ($plugins -match '\(/Requirements/REQ%2DSAL%2D001-Credit-check#acceptance-criteria\)') 'absolute ADO link with anchor'
    Assert ($plugins -match '\(/\.attachments/flow\.png\)') 'image copied to .attachments'
    Assert ($plugins -notmatch '(?m)^---\s*$' -and $plugins -match '\*\*Updated:\*\* 2026-09-30') 'front matter replaced by metadata callout'
    Assert ($plugins -match '\[\[_TOC_\]\]') 'TOC macro added'
    Assert ($plugins -match '```mermaid') 'mermaid fence preserved'
    $reqPage = Get-Content -LiteralPath $req -Raw
    Assert ($reqPage -match '\*\*ID:\*\* REQ-SAL-001') 'page ID included in callout'
    $meeting = Get-Content -LiteralPath (Get-ChildItem -LiteralPath (Join-Path $ado 'Meetings') -Filter '*.md' | Select-Object -First 1).FullName -Raw
    Assert ($meeting -match 'Original notes \(`\.\./\.\./docs/meetings/kickoff\.md`\)') 'link outside wiki turned into plain text'
    Assert (Test-Path -LiteralPath (Join-Path $ado 'Reference/Decisions.md')) 'nested hub generated'

    Write-Host 'Export-Wiki github'
    $gh = Join-Path $work 'gh'
    $r = Invoke-Json 'Export-Wiki.ps1' @{ WikiPath = $wiki; OutPath = $gh; Target = 'github'; ProjectName = 'Contoso' }
    Assert (Test-Path (Join-Path $gh 'Home.md')) 'Home.md created'
    Assert (Test-Path (Join-Path $gh 'Requirements-REQ-SAL-001-Credit-Check.md')) 'flat page name'
    $plugins = Get-Content -LiteralPath (Join-Path $gh 'Code-Plugins.md') -Raw
    Assert ($plugins -match '\(Requirements-REQ-SAL-001-Credit-Check#acceptance-criteria\)') 'flat link with anchor'
    Assert ($plugins -match '\(images/flow\.png\)') 'image copied to images/'
    $sidebar = Get-Content -LiteralPath (Join-Path $gh '_Sidebar.md') -Raw
    Assert ($sidebar -match '\[Plugins\]\(Code-Plugins\)' -and $sidebar -notmatch '\[\[') 'sidebar uses Markdown links'

    Write-Host 'Build-Site'
    $version = (Get-Content -LiteralPath (Join-Path $repoRoot 'plugins/power-platform-llm-wiki/plugin.json') -Raw | ConvertFrom-Json).version
    $siteOut = Join-Path $work '_site'
    $out = & pwsh -NoProfile -File (Join-Path $repoRoot 'scripts/power-platform-llm-wiki/Build-Site.ps1') -OutPath $siteOut -BaseUrl 'https://example.github.io/demo' -RepoUrl 'https://github.com/example/demo'
    Assert ($LASTEXITCODE -eq 0) 'site builds'
    $index = Get-Content -LiteralPath (Join-Path $siteOut 'index.html') -Raw
    Assert ($index -notmatch '\{\{[A-Z_]+\}\}') 'no unresolved placeholders'
    Assert ($index -match 'https://example\.github\.io/demo/assets/og\.png') 'BASE_URL applied to og:image'
    Assert ($index -match [regex]::Escape($version)) 'plugin version rendered'
    Assert ((Test-Path (Join-Path $siteOut '.nojekyll')) -and (Test-Path (Join-Path $siteOut 'images/architecture.svg'))) '.nojekyll and shared SVG images copied'
    Assert ((Get-Content -LiteralPath (Join-Path $siteOut 'sitemap.xml') -Raw) -match 'https://example\.github\.io/demo/wizard\.html') 'sitemap uses BASE_URL and lists the wizard'
    $wizard = Get-Content -LiteralPath (Join-Path $siteOut 'wizard.html') -Raw
    Assert ($wizard -notmatch '\{\{[A-Z_]+\}\}' -and $wizard -match 'chat\.plugins\.marketplaces[\s\S]*example/demo') 'wizard page built with REPO_SLUG'
    Assert ($index -match 'href="wizard\.html"') 'home links the wizard page'
    Assert ($index -match 'copilot plugin marketplace add example/demo' -and $index -match 'claude plugin marketplace add example/demo') 'home shows Copilot CLI and Claude Code install commands'
}
finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "Passed: $script:passes  Failed: $script:failures"
if ($script:failures -gt 0) { exit 1 }
