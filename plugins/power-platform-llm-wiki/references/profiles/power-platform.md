# Profile: Dynamics 365 CE / Power Platform

Load this profile when `project.profiles` contains `power-platform`.

## Source collection

Run `<plugin>/scripts/Get-CodeInventory.ps1` directly on the configured repository path (plugins, workflow activities, PCF controls, web resources, unpacked `Solution.xml`, cloud flows under `Workflows/`, `.csproj`, pipelines). Open only the source files needed to write or update each page.

## `wiki/code/` pages (create only those that apply)

| Page               | Content                                                                       | Suggested diagram     |
| ------------------ | ----------------------------------------------------------------------------- | --------------------- |
| `index.md`         | Component catalog, solutions, last documented commit                          | component `flowchart` |
| `architecture.md`  | Solutions, dependencies, integrations, environments                           | `flowchart`           |
| `datamodel.md`     | Custom tables, key columns, relationships, choices (from unpacked solution)   | `erDiagram`           |
| `plugins.md`       | Plugin / Custom API matrix: class, table, message, stage, mode, business logic | `sequenceDiagram`     |
| `pcf.md`           | PCF controls: purpose, bound properties, host forms/views                     | `flowchart`           |
| `web-resources.md` | Form scripts (OnLoad/OnChange/OnSave) and ribbon commands                     | `sequenceDiagram`     |
| `flows.md`         | Cloud flows: trigger, main actions, connection references, error handling     | `flowchart`           |
| `security.md`      | Security roles, privileges, field security, teams                             | optional              |
| `integrations.md`  | Inbound/outbound interfaces, auth, error handling                             | `sequenceDiagram`     |
| `alm.md`           | Solution layering, pipelines, environment variables, deployment               | `flowchart LR`        |

Split a page per component (e.g. `code/plugins/credit-check.md`) when it grows past ~300 lines.

## Conventions

- Reference Dataverse tables as `` `dv:<logicalname>` ``; show display name and logical name the first time.
- Describe behaviour in business terms first, then technical detail; cite `` `<repo>@<sha>:<path>` `` or `` `<path>` ``.
- Fill `implements:` with requirement IDs when clear, and flag `⚠️ Drift` if the code disagrees with an FDD/TDD.
