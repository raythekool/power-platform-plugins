---
name: power-platform-wiki-update
description: "Update the repo-first LLM Wiki directly from repository files (code, docs, specs, FDD, TDD, ADR, meeting transcripts — no raw/ folder needed) and optional Azure DevOps Boards; also runs deterministic lint (--lint) and publishing to Azure DevOps Wiki or GitHub Wiki (--publish)."
argument-hint: "[<file-or-folder>] [--code] [--docs] [--devops] [--all] [--type meeting|fdd|tdd|adr|doc] [--lint] [--publish]"
user-invocable: true
---

# Update LLM Wiki

`<plugin>` is the plugin root: two folders above this `SKILL.md`. Read `<plugin>/references/conventions.md`, `wiki/wiki.config.yml`, and `wiki/index.md` first. Templates live in `<plugin>/templates/`; profiles in `<plugin>/references/profiles/<profile>.md`.

## Modes

| Argument / flag | Action |
| --- | --- |
| *(no flag)* or `--all` | Run `--code` + `--docs` (if `sources.docs.paths` configured) + `--devops` (if enabled) + `--lint` |
| `--code` | Analyze configured code repos (default `.`) via `Get-CodeInventory.ps1`, update `wiki/code/` (and `wiki/projects/` if multi-repo), link requirements and flag `⚠️ Drift` |
| `--docs` | Detect new/changed files in `sources.docs.paths` via `Get-SourceDelta.ps1` and synthesize them into `wiki/` |
| `<file-or-folder>` `[--type ...]` | Directly read and synthesize one file (or folder) from anywhere in the repo — no `raw/` copy needed |
| `--devops` | Sync Azure DevOps Boards work items via MCP into `wiki/features/` |
| `--lint` | Run `Test-WikiLint.ps1`, fix safe issues (missing index entries, broken links, missing front matter), flag `SEC001` immediately |
| `--publish` | Follow `<plugin>/references/publishing.md`: lint → `Export-Wiki.ps1` → confirm → push |

## Phase 1 — Code (`--code`)

Read `<plugin>/references/profiles/<profile>.md` for each active profile in `wiki.config.yml`. For each entry in `sources.code.repos`:

1. If the repo is external (`url` configured and `path` is not `.`): pull cleanly (`git -C <path> pull --ff-only`, stop and ask if dirty; or clone if missing). Never commit, discard, or push to code repos.
2. **Incremental check**: compare `git -C <path> rev-parse --short HEAD` with the last documented SHA for this repo in `wiki/log.md`. If unchanged, skip. If changed, inspect `git -C <path> diff --name-only <lastSha> HEAD` and update only the affected wiki pages.
3. **Inventory (0 tokens)**:

   ```powershell
   pwsh -NoProfile -File "<plugin>/scripts/Get-CodeInventory.ps1" -Path <path> -OutFile wiki/.cache/inventory-<name>.json
   ```

   Pass `-Include` / `-Exclude` if configured in `wiki.config.yml` (essential for F&O so only custom packages are scanned). Read the inventory summary first; open only the source files needed for the pages being written or updated.
4. **Write / update pages** (create `wiki/code/` on demand; create `wiki/projects/<repo>.md` only when more than one repo is configured):
   - Describe behaviour in business terms first, then technical details, citing `` `<path>` `` or `` `<repo>@<sha>:<path>` ``. Add focused Mermaid diagrams where helpful.
   - **Traceability & drift**: when existing `wiki/requirements/` or `wiki/design/` pages match a component, add the requirement ID to `implements:` and cross-link both pages. If code contradicts an FDD/TDD, add `> ⚠️ **Drift:** ...` with evidence; never silently rewrite requirement intent.

## Phase 2 — Repository documents (`--docs` or `<file-or-folder>`)

Never move or copy files into a `raw/` folder, and never edit source documents in the repo.

1. **Find files to process**:
   - With `--docs`: run `Get-SourceDelta.ps1` against `sources.docs.paths` and `sources.docs.exclude`:

     ```powershell
     pwsh -NoProfile -File "<plugin>/scripts/Get-SourceDelta.ps1" -RepoRoot . -Paths <paths> -Exclude <exclude> -StatePath wiki/.state.json
     ```

   - With an explicit `<file-or-folder>`: read the target directly.
2. **Convert non-Markdown files on the fly**: for `.docx`, `.pptx`, `.xlsx`, `.pdf`, run `markitdown "<file>"` (stdout or into `wiki/.cache/<name>.md`, or use the MarkItDown MCP tool). **Never** write `.md` siblings next to source files in the repo.
3. **Detect type** (override with `--type`):
   - `meeting` (path/content is minutes or transcript) → `<plugin>/templates/meeting.md` → `wiki/meetings/<YYYY-MM-DD>-<slug>.md` (concise synthesis with Q&A, decisions, 🎯 actions, risks — never copy raw transcripts; redact personal e-mails/phones)
   - `fdd` (functional spec / FDD / BBP) → `<plugin>/templates/requirement.md` → `wiki/requirements/<REQ-AREA-NNN>-<slug>.md` (one page per requirement; link to implementing `wiki/code/` pages if already documented)
   - `tdd` (technical spec / architecture) → `<plugin>/templates/design.md` → `wiki/design/<slug>.md` (compare with `wiki/code/` and flag `⚠️ Drift` if they disagree)
   - `adr` (decision record) → `<plugin>/templates/adr.md` → `wiki/decisions/ADR-NNN-<slug>.md`
   - `doc` (any other repo doc) → concise wiki page in the most fitting folder (`wiki/design/`, `wiki/code/`, or `wiki/reference/`).
4. **Update cross-links & state**: link related pages in both directions with relative `.md` links, update `wiki/index.md`, and mark processed files in `wiki/.state.json`:

   ```powershell
   pwsh -NoProfile -File "<plugin>/scripts/Get-SourceDelta.ps1" -RepoRoot . -StatePath wiki/.state.json -MarkProcessed "<rel-path>"
   ```

## Phase 3 — Azure DevOps Boards (`--devops`)

Only when `sources.devops.enabled: true`. Query work items via the configured Azure DevOps MCP server (`ado-remote` or `ado-local`) using the filters in `wiki.config.yml`. Create/update `wiki/features/<id>-<slug>.md` (`type: feature`, `devops_id`, `updated`, `sources: [ado:<id>]`), link related requirements and code pages, and flag `⚠️ Drift` when the board disagrees with documented behaviour. Do not dump raw JSON files into the repository.

## Phase 4 — Lint (`--lint`, always at the end of `--all`)

```powershell
pwsh -NoProfile -File "<plugin>/scripts/Test-WikiLint.ps1" -WikiPath wiki
```

- Auto-fix safe issues: missing `index.md` entries, broken links with an obvious target, legacy `[[...]]` syntax, missing `type`/`updated` front matter. Re-run until clean.
- **Never auto-fix `SEC001`**: remove any secret immediately and warn the user that it may need rotation.

## Phase 5 — Publish (`--publish`)

Read `<plugin>/references/publishing.md` and follow its steps: verify lint has 0 errors → clone target wiki to a temp dir → run `Export-Wiki.ps1` → review warnings and `git status` → ask explicit user confirmation → commit and push → clean up temp dir.

## Bookkeeping

Update `wiki/index.md` for every added/removed page (update `wiki/overview.md` only when the big picture changes) and append a short entry to `wiki/log.md`:

```markdown
## [YYYY-MM-DD] update <mode> | <subject>

- Revision / Sources: <sha or file paths>
- Pages created/updated: <links>
- Notes: <traceability, drift, lint errors/warnings>
```
