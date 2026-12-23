---
type: design
updated: {{YYYY-MM-DD}}
implements: []
sources: [{{docs/tdd-file.md}}]
tags: [{{component}}]
---

# {{Design title}}

> {{What is being built and why, in one paragraph.}}

## Scope

- In scope: {{...}}
- Out of scope: {{...}}

## Solution overview

```mermaid
flowchart LR
    User[{{Actor}}] --> App[{{Application}}]
    App --> Service[{{Component}}]
```

## Components

| Component | Type                                        | Responsibility   | Code page                       |
| --------- | ------------------------------------------- | ---------------- | ------------------------------- |
| {{name}}  | {{plugin / X++ class / flow / integration}} | {{what it does}} | [{{page}}]({{../code/page.md}}) |

## Data model & integrations

{{Tables / entities touched, interfaces, security and deployment notes.}}

## Decisions

- [{{ADR-NNN}}]({{../decisions/ADR-NNN-slug.md}})

## Source references

- `{{docs/tdd-file.md}}`
