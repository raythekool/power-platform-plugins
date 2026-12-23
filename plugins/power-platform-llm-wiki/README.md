<p align="center">
  <img src="../../docs/power-platform-llm-wiki/images/banner.svg" alt="LLM Wiki - code-first knowledge base for Dynamics 365 delivery" width="100%">
</p>

📦 The **LLM Wiki** plugin for GitHub Copilot (VS Code, Copilot CLI) and Claude Code. Full description, install steps and screenshots: see the [plugin guide](../../docs/power-platform-llm-wiki/README.md). It is part of the [power-platform-plugins](../../README.md) marketplace.

Quick install in Claude Code:

```shell
/plugin install power-platform-llm-wiki --marketplace raythekool/power-platform-plugins
```

## 🧱 Components

> [!IMPORTANT]
> Always type the full command name: `/power-platform-wiki-setup`, `/power-platform-wiki-update`, `/power-platform-wiki-query`. Short names (`/init`, `/update`, ...) belong to the tool itself and do not run this plugin. In Claude Code the canonical form is `/power-platform-llm-wiki:power-platform-wiki-setup`; the bare `/power-platform-wiki-setup` works as long as no other command has the same name.

|     | Component                        | Path                                 | Purpose                                                                                                            |
| --- | -------------------------------- | ------------------------------------ | ------------------------------------------------------------------------------------------------------------------ |
| 🤖   | Agent                            | `agents/llm-wiki.agent.md`           | **LLM Wiki** agent: bootstrap on `wiki/wiki.config.yml`, routing to the 3 skills, core rules                       |
| 🧙   | Skill `power-platform-wiki-setup`  | `skills/power-platform-wiki-setup/`  | Quick 3-step setup & reconfiguration (profiles, repo code/docs, optional Azure DevOps Boards MCP, publish target)  |
| 🔄   | Skill `power-platform-wiki-update` | `skills/power-platform-wiki-update/` | Update `wiki/` directly from repo code, repo docs/files (FDD, TDD, ADR, meetings), ADO Boards, `--lint`, `--publish` |
| 💬   | Skill `power-platform-wiki-query`  | `skills/power-platform-wiki-query/`  | Grounded answers from `wiki/index.md` + search, with citations and drift/contradiction alerts                      |
| 📘   | Conventions                      | `references/conventions.md`          | Layout, minimal YAML front matter, relative Markdown links, inline markers                                         |
| 🧩   | Profiles                         | `references/profiles/`               | `power-platform`, `dynamics-fno`, `generic`                                                                        |
| 🌐   | Publishing                       | `references/publishing.md`           | Azure DevOps Wiki / GitHub Wiki procedure                                                                          |
| 📝   | Templates                        | `templates/`                         | `code-component`, `requirement`, `design`, `meeting`, `adr`                                                        |

## 🐚 Scripts (PowerShell 7, JSON output)

| Script                    | Purpose                                                                                                         |
| ------------------------- | --------------------------------------------------------------------------------------------------------------- |
| 🔬 `Get-CodeInventory.ps1` | Deterministic inventory of Power Platform (plugins, PCF, solutions, flows, pipelines) and F&O `Ax*` metadata    |
| 🔁 `Get-SourceDelta.ps1`   | Repo-first incremental change detection (SHA-256) on configured doc folders/globs without a `raw/` folder       |
| ✅ `Test-WikiLint.ps1`     | Minimal front matter, relative links, legacy `[[...]]`, `index.md` coverage, orphans, `TRC001`, secrets `SEC001` |
| 🚚 `Export-Wiki.ps1`       | Conversion for Azure DevOps Wiki (`.order`, `%2D`, absolute links, `.attachments`) or GitHub Wiki (`_Sidebar`)  |
| 🧰 `LlmWiki.Common.ps1`    | Shared helpers (UTF-8 I/O, front matter, links, glob matching)                                                  |
