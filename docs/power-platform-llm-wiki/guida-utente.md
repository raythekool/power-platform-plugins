# 📖 Guida utente - LLM Wiki

Guida pratica per usare il plugin **LLM Wiki** (`power-platform-llm-wiki`) su progetti Dynamics 365 (Power Platform / CE e Finance & Operations).

## 🧭 Come funziona

La wiki vive direttamente nel repository del progetto (`wiki/`) ed è **repo-first**:
- legge **codice e documenti direttamente dai file del repository** (nessuna cartella `raw/` obbligatoria, nessuna copia `.engine/` vendored);
- se hai verbali Teams, transcript o FDD/TDD, li metti dove preferisci nel repo (ad es. in una cartella dedicata `docs/meetings/` o `specs/`) e li processi direttamente da lì;
- le approvazioni passano dalle normali **Pull Request Git**;
- quando vuoi condividere la wiki col resto del team, la esporti su **Azure DevOps Wiki** o **GitHub Wiki**.

## 🚀 Installazione

Aggiungi il marketplace `raythekool/power-platform-plugins` nel tuo strumento:

- **VS Code (GitHub Copilot)**: abilita *Chat > Plugins: Enabled*, aggiungi `raythekool/power-platform-plugins` a `chat.plugins.marketplaces`, installa `@agentPlugins power-platform-llm-wiki` e seleziona l'agente **LLM Wiki**.
- **GitHub Copilot CLI**:
  ```shell
  copilot plugin marketplace add raythekool/power-platform-plugins
  copilot plugin install power-platform-llm-wiki@power-platform-plugins
  ```
- **Claude Code**:
  ```shell
  claude plugin install power-platform-llm-wiki --marketplace raythekool/power-platform-plugins
  ```

Prerequisiti: PowerShell 7 (`pwsh`) e `git`. Opzionali: `markitdown` per leggere al volo `.docx`/`.pdf`/`.pptx`/`.xlsx`, Git Credential Manager / `gh` per pubblicare, e Azure DevOps MCP (Entra ID, senza PAT) se abiliti Azure DevOps Boards.

## ⚡ I 3 comandi

Usa sempre il nome completo del comando (i nomi brevi come `/init` o `/update` appartengono allo strumento host):

| Comando | Cosa fa |
| --- | --- |
| `/power-platform-wiki-setup` | Setup iniziale in 3 domande (o riconfigurazione in qualsiasi momento). Crea `wiki/wiki.config.yml`, `wiki/index.md`, `wiki/overview.md`, `wiki/log.md` e l'eventuale MCP per Azure DevOps Boards. |
| `/power-platform-wiki-update` | Aggiorna la wiki da tutte le sorgenti configurate (codice del repo, cartelle documenti configurate, Azure DevOps Boards) ed esegue il lint. Supporta flag mirati: `--code`, `--docs`, `--devops`, `--lint`, `--publish`, oppure un singolo percorso `<file-o-cartella>` (`--type meeting|fdd|tdd|adr|doc`). |
| `/power-platform-wiki-query <domanda>` | Risponde solo dalle pagine in `wiki/`, citando i link e segnalando eventuali `⚠️ Drift` tra specifiche e codice. |

## 🔄 Flusso quotidiano

1. **Prima volta**: lancia `/power-platform-wiki-setup` dalla root del repository e rispondi alle 3 domande (profili, sorgenti, eventuale target di pubblicazione).
2. **Documenta il codice**: lancia `/power-platform-wiki-update --code`. Lo script `Get-CodeInventory.ps1` estrae a 0 token plugin C#, PCF, solution, flows, pipeline e oggetti F&O `Ax*`; l'agente scrive le pagine in `wiki/code/` e le collega ai requisiti esistenti.
3. **Documenti e verbali**: salva un FDD, TDD, ADR o verbale nella tua cartella del repo (es. `docs/meetings/2026-10-01-kickoff.md` o `specs/fdd.docx`) e lancia `/power-platform-wiki-update docs/meetings/2026-10-01-kickoff.md` (oppure aggiungi la cartella in `sources.docs.paths` e usa `/power-platform-wiki-update --docs`). I file Office/PDF vengono convertiti al volo senza creare file `.md` accanto agli originali.
4. **Controllo e pubblicazione**: `/power-platform-wiki-update --lint` verifica link, `index.md`, `TRC001` e segreti (`SEC001`). `/power-platform-wiki-update --publish` converte e pubblica su Azure DevOps Wiki o GitHub Wiki previa tua conferma.

## 🔄 Migrazione dalla v4 (`llm-wiki/`)

Se aggiorni un progetto già inizializzato con la v4:
1. Elimina `llm-wiki/.engine/` e `llm-wiki/AGENTS.md` (dalla v5 il plugin esegue direttamente i propri script).
2. Sposta `llm-wiki/wiki/` in `wiki/` (eventuali campi v4 come `status`/`owner` nel front matter sono innocui e non causano errori di lint).
3. Sposta eventuali documenti utili da `llm-wiki/raw/` (es. verbali o specifiche) in una normale cartella del repo come `docs/meetings/` o `specs/`, poi elimina `llm-wiki/raw/` e `llm-wiki/.state/`.
4. Lancia `/power-platform-wiki-setup` per generare `wiki/wiki.config.yml` (schema v5) e aggiornare `.github/copilot-instructions.md` e `.gitignore`, quindi `/power-platform-wiki-update --lint`.

## 📚 Riferimenti

- [Wizard di configurazione](wizard-configurazione.md)
- [Convenzioni wiki](../../plugins/power-platform-llm-wiki/references/conventions.md)
- [Pubblicazione ADO / GitHub Wiki](../../plugins/power-platform-llm-wiki/references/publishing.md)
