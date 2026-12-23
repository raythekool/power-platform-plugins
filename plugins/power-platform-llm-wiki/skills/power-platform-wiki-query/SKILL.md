---
name: power-platform-wiki-query
description: "Answer a project question grounded strictly in wiki/ pages: reads wiki/index.md and searches wiki/, cites every claim with links, surfaces drift/contradictions and gaps, and can optionally save reusable answers in wiki/faq/."
argument-hint: "<question>"
user-invocable: true
---

# Query the wiki

## Procedure

1. Read `wiki/index.md` first and use text search (`grep`) inside `wiki/` for key terms, requirement IDs, component names, tables, or work item IDs mentioned in the question.
2. Open only the candidate pages that matter (requirements, design and code pages answer "what/why/how"; meetings and decisions answer "who decided what, when"). Follow links only when the answer spans another page.
3. Answer strictly from the wiki:
   - cite every claim with its wiki link (e.g. `[REQ-SAL-001](wiki/requirements/REQ-SAL-001-credit-check.md)`);
   - surface any `⚠️ Drift` or `⚠️ Contradiction` markers relevant to the answer;
   - state clearly what the wiki does not cover.
4. If the wiki has no answer: reply **"Not documented yet."** and propose the matching command (`/power-platform-wiki-update --code`, `/power-platform-wiki-update <file>`, `/power-platform-wiki-update --devops`). Do not fill gaps from general knowledge.
5. Only if the user asks to save the answer, create `wiki/faq/<slug>.md` (`type: faq`, `updated: <today>`, `sources: [...]`), add it to `wiki/index.md`, and append a `query` line to `wiki/log.md`.
