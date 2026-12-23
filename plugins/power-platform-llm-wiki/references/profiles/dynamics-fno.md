# Profile: Dynamics 365 Finance & Operations

Load this profile when `project.profiles` contains `dynamics-fno`.

## Source collection

Run `<plugin>/scripts/Get-CodeInventory.ps1` directly on the configured repository path, using `include` globs in `wiki.config.yml` for **custom** packages only (e.g. `["Metadata/ContosoExt/**"]`). Never inventory standard Microsoft packages (`ApplicationSuite`, `ApplicationPlatform`, ...).

The inventory extracts model descriptors (`Descriptor/*.xml`) and `Ax*` metadata (`AxTable`, `AxTableExtension`, `AxClass` incl. `ExtensionOf` and `next` Chain-of-Command calls, `AxForm`, `AxDataEntityView`, `AxEnum`, `AxEdt*`, `AxSecurity*`, `AxMenuItem*`) plus pipelines. Open object XML files only when a page needs method-level detail from `<Source>` CDATA.

## `wiki/code/` pages (create only those that apply)

| Page               | Content                                                                        | Suggested diagram                    |
| ------------------ | ------------------------------------------------------------------------------ | ------------------------------------ |
| `index.md`         | Models (name, layer, publisher, references), object counts, last commit        | `flowchart` of models and references |
| `architecture.md`  | Packages/models, integrations, ISV dependencies                                | `flowchart`                          |
| `datamodel.md`     | Custom tables and table extensions: fields (EDT/enum), relations, indexes      | `erDiagram`                          |
| `extensions.md`    | Chain of Command and event handlers: target, method, `next` call, business logic | `classDiagram` / `sequenceDiagram`   |
| `classes.md`       | Custom classes: services, SysOperation controllers/contracts, batch jobs       | `classDiagram`                       |
| `forms.md`         | Custom forms, form extensions, data sources, menu items                        | optional                             |
| `data-entities.md` | Data entities: public name/collection, data sources, DMF/OData usage           | `flowchart`                          |
| `security.md`      | Privileges → duties → roles with entry points                                  | `flowchart`                          |
| `integrations.md`  | Custom services, OData/DMF, Business Events                                    | `sequenceDiagram`                    |
| `alm.md`           | Build pipeline, deployable packages, release process                           | `flowchart LR`                       |

## Conventions

- Reference objects as `` `<AxType>:<Name>` `` (e.g. `` `AxClass:SalesFormLetter_Contoso_Extension` ``).
- For extensions, always state the **standard object being extended**, the method, and whether `next` is called.
- Separate new objects from extensions of standard objects; flag `⚠️ Drift` when code disagrees with an FDD/TDD.
