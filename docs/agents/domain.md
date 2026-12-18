# Domain Docs

## Before exploring, read these

- **`GLOSSARY.md`** at the repo root for canonical domain vocabulary.
- **`docs/adr/`** (when present) for architectural decisions touching the area under change.

When `docs/adr/` is absent, continue the current task; create ADRs or update `GLOSSARY.md` when a new domain term or cross-layer decision resolves.

## Layout

```text
/
├── GLOSSARY.md
├── docs/adr/        (created lazily)
├── Sources/
│   ├── DayFocusCore/
│   └── DayFocus/
└── Tests/DayFocusCoreTests/
```

## Vocabulary and ADR discipline

- Use canonical terms from `GLOSSARY.md` verbatim in issue titles, proposals, hypotheses, and test names; avoid every listed `_Avoid_` synonym.
- When a required concept is missing from `GLOSSARY.md`, check whether an existing term fits or add the canonical term and `_Avoid_` list once settled.
- Surface any contradiction with an existing ADR explicitly:

> _Contradicts ADR-0001 (example title), worth reopening because..._
