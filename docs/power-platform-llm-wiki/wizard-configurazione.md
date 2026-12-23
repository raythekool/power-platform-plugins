# 🧙 Wizard di configurazione (`/power-platform-wiki-setup`)

Guida rapida passo passo per eseguire `/power-platform-wiki-setup` dalla root del repository del progetto. Lo stesso comando è idempotente e può essere rilanciato in qualsiasi momento per modificare la configurazione.

## Prima di iniziare

- Verifica di avere **PowerShell 7** (`pwsh --version`) e **git**.
- Apri la root del repository del progetto nel tuo strumento (VS Code, Copilot CLI o Claude Code).

## I 3 passi del wizard

### Passo 1 — Progetto

- **Nome del progetto** (default: nome della cartella corrente).
- **Lingua della wiki** (default: `it`).
- **Profili** (multi-selezione):
  - `power-platform` — Dynamics 365 CE / Dataverse (plugin, PCF, web resources, solution unpacked, cloud flows, pipeline);
  - `dynamics-fno` — Finance & Operations (`Ax*` metadata e `Descriptor/*.xml` dei pacchetti custom);
  - `generic` — .NET, Azure Functions, API, integrazioni.
- **Strumenti del team** (`vscode`, `copilot-cli`, `claude-code`): decide quali file di istruzioni/MCP scrivere.

### Passo 2 — Sorgenti (repo-first)

- **Codice**: per default analizza il repository corrente (`.`). Per progetti F&O limita la scansione ai soli pacchetti custom con `include` (es. `["Metadata/ContosoExt/**"]`). Puoi aggiungere altri repository locali/git se il progetto è multi-repo.
- **Documenti del repository** *(opzionale)*: cartelle o glob già presenti nel repo da monitorare in modo incrementale (es. `docs/**`, `meetings/**`, `specs/**`). Non serve creare una cartella `raw/`: puoi sempre passare anche un singolo file direttamente a `/power-platform-wiki-update <percorso>`.
- **Azure DevOps Boards** *(opzionale)*: `organization`, `project` ed eventuali `area_paths`. L'autenticazione avviene via Microsoft Entra ID attraverso il server MCP (`ado-remote` / `ado-local`): non viene mai richiesto un PAT.

### Passo 3 — Pubblicazione *(opzionale)*

- **Nessuna**: la wiki vive e si consulta direttamente in `wiki/` nel repository.
- **Azure DevOps Wiki**: project wiki (`organization`, `project`, `wiki_name`) oppure code wiki (`repo`, `branch`, `path`) e `mount_folder` opzionale.
- **GitHub Wiki**: `repo` nel formato `owner/repo`.

## Verifica finale

Al termine del setup troverai nel progetto solo l'essenziale:
- `wiki/wiki.config.yml`, `wiki/index.md`, `wiki/overview.md`, `wiki/log.md`
- blocco `## LLM Wiki` in `.github/copilot-instructions.md` (e import in `CLAUDE.md` se hai scelto Claude Code)
- `.vscode/mcp.json` / `.mcp.json` solo se hai abilitato Azure DevOps Boards
- `wiki/.cache/` e `wiki/dist/` aggiunti a `.gitignore`

Prossimo comando consigliato: `/power-platform-wiki-update`.
