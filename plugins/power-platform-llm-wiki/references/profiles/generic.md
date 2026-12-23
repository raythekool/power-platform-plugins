# Profile: Generic code (integrations, Azure, .NET, web)

Load this profile when `project.profiles` contains `generic`, or for repositories that are neither Power Platform nor F&O (Azure Functions, Logic Apps, APIs, middleware).

## Source collection

Run `<plugin>/scripts/Get-CodeInventory.ps1` directly on the repository (languages, `.csproj`, pipelines), then read key entry points (`Program.cs`, `host.json`, `*.bicep` / `*.tf`, OpenAPI specs) as needed.

## `wiki/code/` pages (create only those that apply)

| Page              | Content                                                                              | Suggested diagram |
| ----------------- | ------------------------------------------------------------------------------------ | ----------------- |
| `index.md`        | Projects, runtimes, last commit                                                      | `flowchart`       |
| `architecture.md` | Components, hosting, data stores, external systems                                   | `flowchart`       |
| `<component>.md`  | Per deployable component: responsibility, interfaces, configuration, error handling  | `sequenceDiagram` |
| `integrations.md` | Contracts (OpenAPI / message schemas), auth, retry, monitoring                       | `sequenceDiagram` |
| `alm.md`          | Build/release pipelines, infrastructure as code, environments                        | `flowchart LR`    |

Fill `implements:` with requirement IDs when applicable.
