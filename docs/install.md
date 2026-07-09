# Install Architect Protocol

This document explains how to install the `architect/` workspace template into a software repository.

---

## Current Install Method

Until install scripts are finalized, copy the template directory into the target repository root.

From the root of this repository:

```bash
cp -R templates/architect /path/to/target-repo/architect
```

From inside the target repository, if this repository is available as a sibling directory:

```bash
cp -R ../architect-protocol/templates/architect ./architect
```

On Windows PowerShell:

```powershell
Copy-Item -Recurse -Force ..\architect-protocol\templates\architect .\architect
```

---

## Expected Result

The target repository should contain:

```txt
architect/
├─ README.md
├─ PROJECT.md
├─ ASSIGNMENT.md
├─ HANDOFF.md
├─ reports/
│  ├─ SKILL.md
│  ├─ reports.registry.json
│  └─ .cache/
├─ pending/
├─ active/
├─ resolved/
├─ discontinued/
└─ archived/
```

---

## First-Time Setup In Target Repository

After installing the template:

1. Read `architect/README.md`.
2. Fill in `architect/PROJECT.md` with project-specific rules.
3. Keep `architect/ASSIGNMENT.md` empty or marked inactive until there is active work.
4. Use `architect/HANDOFF.md` when work spans multiple runs.
5. Keep `architect/reports/reports.registry.json` valid JSON.

---

## Project Adapter Setup

Use `architect/PROJECT.md` for local rules such as:

- project name
- primary language
- build commands
- test commands
- lint commands
- smoke checks
- generated files
- public API boundaries
- framework registration behavior
- plugin loading behavior
- security-sensitive files
- files agents should avoid touching

Do not put project-specific assumptions into the generic protocol files unless the target repository intentionally forks the protocol.

---

## Updating An Existing Install

When updating an existing `architect/` directory from a newer Architect Protocol release:

1. Compare the existing `architect/README.md` with `templates/architect/README.md`.
2. Preserve project-specific content in `architect/PROJECT.md`.
3. Do not overwrite active entries, reports, assignment files, or handoff files without review.
4. Update only the generic protocol files unless the user explicitly approves a full refresh.

Recommended safe-update targets:

```txt
architect/README.md
architect/reports/SKILL.md
```

Usually preserve:

```txt
architect/PROJECT.md
architect/ASSIGNMENT.md
architect/HANDOFF.md
architect/reports/reports.registry.json
architect/pending/**
architect/active/**
architect/resolved/**
architect/discontinued/**
architect/archived/**
```

---

## Future Scripted Install

The planned scripts will live at:

```txt
scripts/install-architect.ps1
scripts/install-architect.sh
```

They should be implemented last, after the template files and documentation stabilize.
