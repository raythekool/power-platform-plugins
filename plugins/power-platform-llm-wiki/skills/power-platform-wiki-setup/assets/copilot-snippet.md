## LLM Wiki

This project maintains a repo-first knowledge base in `wiki/` using the `power-platform-llm-wiki` plugin (`/power-platform-wiki-setup`, `/power-platform-wiki-update`, `/power-platform-wiki-query`).

- Configuration: `wiki/wiki.config.yml`. Catalog: `wiki/index.md`.
- Answer project questions from `wiki/` pages and cite them; otherwise say "Not documented yet".
- Use relative Markdown links (never `[[...]]`) and never commit secrets to wiki pages.
