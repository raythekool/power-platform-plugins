<p align="center">
  <img src="images/banner.svg" alt="LLM Wiki - repo-first knowledge base for Dynamics 365 delivery" width="100%">
</p>

<p align="center">
  <b>📖 Documentation that stays aligned with the code.</b><br>
  A lightweight, repo-first agent plugin for Dynamics 365 projects: Customer Engagement / Power Platform and Finance &amp; Operations.
</p>

<p align="center">
  <a href="#-install">🚀 Install</a> ·
  <a href="#-quick-start">⚡ Quick start</a> ·
  <a href="guida-utente.md">🇮🇹 Guida utente</a> ·
  <a href="wizard-configurazione.md">🧙 Setup wizard</a> ·
  <a href="../../CONTRIBUTING.md">🤝 Contributing</a>
</p>

---

## ✨ What you get

|                                   |                                                                                                                                                                                                       |
| --------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 🧬 **Repo-first, no `raw/` copy** | Reads code and project documents (FDD, TDD, ADR, meeting minutes/transcripts) directly from your repository — no mandatory `raw/` folder and no vendored `.engine/` copy.                            |
| 📐 **Clean templates**            | Lightweight templates for code components, requirements (FDD), technical design (TDD), ADRs and meeting minutes with minimal YAML front matter (`type`, `updated`, `sources`, `tags`).                |
| 💸 **Low token cost**             | Deterministic PowerShell 7 scripts handle code inventory, incremental doc diffing, linting and wiki export at 0 LLM tokens.                                                                           |
| 🌐 **Publish anywhere**           | Export and push to Azure DevOps Wiki (project or code wiki) or GitHub Wiki from the same canonical Markdown.                                                                                          |
| 💬 **Grounded Q&A**               | `/power-platform-wiki-query` answers strictly from `wiki/` pages with links and flags any `⚠️ Drift` between specs and code.                                                                          |

## 🧭 How it works

<p align="center">
  <img src="images/architecture.svg" alt="Repository code, documents and Azure DevOps Boards are synthesized into wiki/, then optionally published to Azure DevOps Wiki or GitHub Wiki" width="100%">
</p>

## 🚀 Install

The plugin is published in the [power-platform-plugins](../../README.md) marketplace (`raythekool/power-platform-plugins`) for **VS Code**, **GitHub Copilot CLI** and **Claude Code**.

### 🟦 VS Code (GitHub Copilot)

1. In VS Code settings enable **Chat > Plugins: Enabled**.
2. Add `raythekool/power-platform-plugins` to **Chat > Plugins: Marketplaces** (`chat.plugins.marketplaces`).
3. In the Extensions view search `@agentPlugins power-platform-llm-wiki` and install.
4. Select the **LLM Wiki** agent in the chat agent picker.

### ⌨️ GitHub Copilot CLI

```shell
copilot plugin marketplace add raythekool/power-platform-plugins
copilot plugin install power-platform-llm-wiki@power-platform-plugins
```

### 🟠 Claude Code

```shell
claude plugin install power-platform-llm-wiki --marketplace raythekool/power-platform-plugins
```

> [!IMPORTANT]
> Always type the full command name: `/power-platform-wiki-setup`, `/power-platform-wiki-update`, `/power-platform-wiki-query`. Short names (`/init`, `/update`, ...) belong to the host tool itself. In Claude Code the canonical form is `/power-platform-llm-wiki:power-platform-wiki-<skill>`.

> [!NOTE]
> Requirements: 🐚 PowerShell 7 (`pwsh`) and 🌿 git. Optional: `markitdown` for on-the-fly `.docx`/`.pdf`/`.pptx`/`.xlsx` reading, Git Credential Manager / `gh` for publishing, and the Azure DevOps MCP server (Entra ID, no PAT) when syncing Boards.

## ⚡ Quick start

<p align="center">
  <img src="images/workflow.svg" alt="Three-step workflow: setup, update, query" width="100%">
</p>

| Step | Command | Result |
| --- | --- | --- |
| 1️⃣ | `/power-platform-wiki-setup` | Quick 3-step setup (profiles, repo code & optional doc folders, optional ADO Boards MCP & publish target). Creates `wiki/wiki.config.yml` and seed pages. |
| 2️⃣ | `/power-platform-wiki-update` | Runs code inventory on the repo, detects changed doc folders, syncs ADO Boards (if enabled), updates `wiki/` and runs lint. |
| 3️⃣ | `/power-platform-wiki-update docs/meetings/kickoff.md` | Synthesizes any single file or folder (verbale, FDD, TDD, ADR) directly from its path in the repo. |
| 4️⃣ | `/power-platform-wiki-update --publish` | Verifies lint, converts Markdown with `Export-Wiki.ps1`, asks confirmation and pushes to Azure DevOps Wiki or GitHub Wiki. |
| 5️⃣ | `/power-platform-wiki-query "how is credit check implemented?"` | Answers strictly from `wiki/` pages with links and flags any `⚠️ Drift`. |

## 📁 What `/power-platform-wiki-setup` adds to a project

```text
<project>/
├── .github/copilot-instructions.md   # short ## LLM Wiki section
├── CLAUDE.md                         # only if Claude Code is selected
├── .vscode/mcp.json / .mcp.json      # only if Azure DevOps Boards is enabled
└── wiki/
    ├── wiki.config.yml               # project configuration (~35 lines)
    ├── index.md  overview.md  log.md
    └── code/  requirements/  design/  features/  meetings/  decisions/   # created on demand
```

Zero `.engine/` copy, zero mandatory `raw/` tree, zero empty `.placeholder` folders.

## 🧩 Profiles

| Profile | Code analyzed from the repo | Main `wiki/code/` pages |
| --- | --- | --- |
| ☁️ `power-platform` | Plugins, workflow activities, PCF, web resources, unpacked `Solution.xml`, cloud flows, pipelines | data model, plugins, PCF, web resources, flows, security, integrations, ALM |
| 🏭 `dynamics-fno` | Custom package `Descriptor/*.xml` and `Ax*` metadata (tables, extensions, Chain of Command, data entities, security) | data model, extensions, classes, data entities, security, integrations, ALM |
| 🔌 `generic` | `.csproj`, entry points, IaC, pipelines | architecture, components, integrations, ALM |

## 📚 Documentation

| Document | Audience |
| --- | --- |
| 🇮🇹 [guida-utente.md](guida-utente.md) | Project teams: installation, setup, daily workflow, publishing, queries |
| 🧙 [wizard-configurazione.md](wizard-configurazione.md) | Step-by-step setup guide (Italian) — [Interactive web version](https://raythekool.github.io/power-platform-plugins/power-platform-llm-wiki/wizard.html) |
| 📘 [conventions.md](../../plugins/power-platform-llm-wiki/references/conventions.md) | Wiki layout, minimal front matter, links and markers |
| 🌐 [publishing.md](../../plugins/power-platform-llm-wiki/references/publishing.md) | Publishing to Azure DevOps Wiki and GitHub Wiki |
| 🤝 [CONTRIBUTING.md](../../CONTRIBUTING.md) | Plugin maintainers: conventions, tests, release |

## 🛠️ Development

```powershell
pwsh ./scripts/power-platform-llm-wiki/Validate-Plugin.ps1 -Human
pwsh ./tests/power-platform-llm-wiki/Invoke-Tests.ps1
pwsh ./scripts/power-platform-llm-wiki/Build-Site.ps1
```

📜 Version history: [CHANGELOG.md](../../plugins/power-platform-llm-wiki/CHANGELOG.md).
