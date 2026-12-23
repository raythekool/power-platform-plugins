---
name: power-platform-wiki-setup
description: "Initialize or reconfigure a repo-first LLM Wiki in wiki/ (no raw/ folder, no vendored .engine/): 3-step setup for project profiles (power-platform, dynamics-fno, generic), sources (current repo code, optional repo doc folders, optional Azure DevOps Boards via MCP), and optional publishing (Azure DevOps Wiki / GitHub Wiki). Idempotent: safe to re-run anytime to change settings."
argument-hint: "Run from the project root to initialize or update wiki/wiki.config.yml"
user-invocable: true
---

# Setup / Configure LLM Wiki

`<plugin>` is the plugin root: two folders above this `SKILL.md`. This skill creates or updates configuration and minimal scaffolding only; it never rewrites existing wiki content pages.

## Prerequisites

Check `pwsh --version` first (PowerShell 7+ is required for the deterministic scripts in `<plugin>/scripts/`). If `pwsh` is missing, stop and tell the user to install PowerShell 7.

## Quick 3-step wizard

If `wiki/wiki.config.yml` already exists, show a compact summary of the current settings and pre-fill every answer. Ask one step at a time (or let the user say "change only X"):

1. **Project**:
   - Project name (default: current folder name)
   - Content language (default: `it`)
   - Profiles (multi-select): `power-platform` (Dynamics 365 CE / Dataverse), `dynamics-fno` (Finance & Operations), `generic` (.NET / Azure / integrations)
   - Agent tools used by the team (multi-select): `vscode`, `copilot-cli`, `claude-code` (pre-select the current tool)
2. **Sources** (repo-first — no `raw/` folder required):
   - **Code**: current repository (`.`) by default; optionally add `include`/`exclude` globs (for F&O, limit to custom packages like `Metadata/ContosoExt/**`) or extra external repos (`name`, `path`, optional `url`/`branch`).
   - **Repository documents** (optional): folders or globs already in the repo to track incrementally (e.g. `docs/**`, `meetings/**`, `specs/**`). Remind the user they can also pass any file path directly to `/power-platform-wiki-update <path>` at any time (including meeting transcripts dropped in a dedicated folder).
   - **Azure DevOps Boards** (optional): `organization`, `project`, optional `area_paths`. Uses Microsoft Entra ID via MCP — never ask for a PAT.
3. **Publishing** (optional):
   - None, **Azure DevOps Wiki** (project wiki: `organization`, `project`, `wiki_name`; or code wiki: `repo`, `branch`, `path`; optional `mount_folder`), or **GitHub Wiki** (`repo: owner/repo`).

Show the resolved config and the files that will be created/updated, and ask for confirmation before writing.

## File generation (idempotent)

1. **Seed `wiki/`** (create only missing files — never create empty subfolders or `.placeholder` files):
   - `wiki/wiki.config.yml` from `assets/wiki.config.yml` (merge with existing keys if reconfiguring).
   - `wiki/index.md` from `assets/wiki-index.md` (fill `{{Project name}}` and `{{YYYY-MM-DD}}`).
   - `wiki/overview.md` (`type: overview`, `updated: <today>`, `# <Project name> - Overview`, one-paragraph stub).
   - `wiki/log.md` (`type: log`, `updated: <today>`, `# Log`).
2. **MCP configuration** (only when Azure DevOps Boards is enabled, or if `markitdown-mcp` is installed and requested) from `assets/mcp-servers.json`:
   - `vscode` in `project.tools`: merge entries into `.vscode/mcp.json` under `servers`.
   - `copilot-cli` or `claude-code` in `project.tools`: merge entries into `.mcp.json` under `mcpServers` (keep `type` on every entry).
   - Keep unrelated servers untouched. Write nothing when no MCP server is needed.
3. **Agent instructions** from `assets/copilot-snippet.md`:
   - Append to `.github/copilot-instructions.md` (or replace an existing `## LLM Wiki` section up to the next `## ` heading).
   - If `claude-code` is in `project.tools`: ensure `CLAUDE.md` contains `@.github/copilot-instructions.md` without duplicating it.
4. **`.gitignore`**: ensure a `# LLM Wiki` block with `wiki/.cache/` and `wiki/dist/`.

## Verification & next steps

Run:

```powershell
pwsh -NoProfile -File "<plugin>/scripts/Test-WikiLint.ps1" -WikiPath wiki
```

Verify 0 errors and valid JSON on any MCP files written. Append a `setup` entry to `wiki/log.md`.

Always show the full command names in the next steps:
- `/power-platform-wiki-update` — analyze the repo code, changed doc folders, and enabled sources
- `/power-platform-wiki-update <file-or-folder>` — synthesize a specific document, FDD, TDD, ADR or meeting transcript directly from the repo
- `/power-platform-wiki-update --lint` / `--publish` — validate or publish to Azure DevOps Wiki / GitHub Wiki
- `/power-platform-wiki-query <question>` — ask questions grounded in `wiki/`
