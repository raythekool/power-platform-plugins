# LLM Wiki - Conventions

Repo-first project knowledge base stored in `wiki/` (or the configured wiki folder). Source code and project documents are read directly from the repository — no mandatory `raw/` folder, no vendored `.engine/` copy. Reviews happen through normal Git pull requests.

## Layout

```text
wiki/
├── wiki.config.yml   # project configuration
├── index.md          # catalog: one line per page, grouped by folder (read first)
├── overview.md       # big-picture project synthesis
├── log.md            # append-only operation log
├── code/             # created on demand (as-built code documentation)
├── requirements/     # created on demand (functional requirements REQ-...)
├── design/           # created on demand (technical design / TDD)
├── features/         # created on demand (Azure DevOps work items)
├── projects/         # created on demand (only when multiple repos are configured)
├── meetings/         # created on demand (meeting syntheses, never raw transcripts)
├── decisions/        # created on demand (ADR-NNN)
├── faq/              # created on demand (saved query answers)
├── .state.json       # SHA-256 hashes of processed repo docs (small, commit or ignore)
├── .cache/           # temporary inventories / conversions (git-ignored)
└── dist/             # publish output (git-ignored)
```

Create subfolders only when writing their first page. Never create empty folders or `.placeholder` files.

## Minimal YAML front matter

Every page starts with compact YAML front matter:

```yaml
---
type: code | requirement | design | feature | project | meeting | decision | faq | index | overview | log
updated: 2026-10-01
sources: [src/Plugins/CreditCheckPlugin.cs, docs/fdd-sales.docx, ado:US-128]
tags: [sales]
# optional, only when applicable:
req_id: REQ-SAL-001
adr_id: ADR-001
devops_id: "US-128"
implements: [REQ-SAL-001]
date: 2026-09-30
participants: [Name, Name]
---
```

Body: one `#` title, a short `>` summary paragraph, then structured sections. Templates live in `<plugin>/templates/`; translate headings to `project.language`.

## Links & citations

- Internal links are **relative Markdown links with `.md`**: `[REQ-SAL-001](../requirements/REQ-SAL-001-credit-check.md)`. Anchors are allowed (`page.md#section`).
- Never use `[[wiki links]]`: `Export-Wiki.ps1` converts Markdown links for Azure DevOps Wiki or GitHub Wiki.
- Reference repository files as inline code (`` `src/Plugins/CreditCheckPlugin.cs` `` or `` `repo@sha:path` ``), not as Markdown links — repository files are not published to the wiki.
- Avoid emoji inside link text; emoji are fine in headings and callout markers.

## Inline markers

```text
> ⚠️ **Drift:** the FDD says X, the code does Y (`src/Plugins/Credit.cs`).
> ⚠️ **Contradiction:** [Page A](a.md) says X, [Page B](b.md) says Y.
- 🎯 **Action:** @Owner - what by YYYY-MM-DD.
```

## Diagrams

Use fenced ```` ```mermaid ```` blocks (`flowchart`, `sequenceDiagram`, `erDiagram`, `classDiagram`) wherever a diagram clarifies architecture, flows, or data models. Both Azure DevOps Wiki and GitHub Wiki render Mermaid natively.

## Rules

- **Code is the primary source** for as-built behaviour; specs/FDD/TDD describe intent. When they disagree, document both and flag `⚠️ Drift`.
- **Never edit source documents** in the repository when updating the wiki. For binary documents (`.docx`, `.pdf`, `.pptx`, `.xlsx`), convert on the fly (`markitdown <file>` to stdout or into `wiki/.cache/`) — never leave sibling `.md` files next to originals.
- **No secrets** in wiki pages (passwords, keys, connection strings, tokens). Keep only participant names and roles in meeting summaries (no personal e-mails or phone numbers).
- **Special files**: keep `index.md` updated with every page (`- [Title](folder/page.md) - one-line summary`); update `overview.md` only when the big picture changes; `log.md` is append-only (`## [YYYY-MM-DD] <mode> | <subject>`).
