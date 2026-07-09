# Architect Protocol

Architect Protocol is a portable `architect/` workspace convention for software repositories.

It gives humans and AI coding agents a durable place to record plans, investigations, reports, handoffs, decisions, blockers, verification notes, discontinued work, and resolved engineering work.

The goal is simple: make project work resumable without depending on chat history.

---

## What Architect Protocol Installs

Architect Protocol installs a structured workspace into a target repository as:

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

The installed folder name should remain `architect/` in the target project.

Template versions and variants belong in this protocol repository, not in the target repository path.

---

## Template Sources vs Installed Workspace

This repository can contain multiple installable template sources.

A template source may be:

- versioned
- role-specific
- project-stack-specific
- experimental
- deprecated
- custom

Examples:

```txt
templates/core/architect-v1.0/
templates/roles/code-reviewer-v1.0/
templates/roles/security-auditor-v1.0/
templates/custom/java-spring-v1.0/
templates/custom/node-typescript-v1.0/
```

When installed into another repository, the selected template is copied as:

```txt
architect/
```

Do not install versioned folders such as `architect-v1.0/` into target projects unless explicitly requested.

---

## Repository Layout

Recommended source repository layout:

```txt
architect-protocol/
├─ README.md
├─ LICENSE
├─ CHANGELOG.md
├─ templates/
│  ├─ templates.registry.json
│  ├─ core/
│  │  └─ architect-v1.0/
│  │     ├─ architect.template.json
│  │     └─ files/
│  │        └─ architect/
│  │           ├─ README.md
│  │           ├─ PROJECT.md
│  │           ├─ ASSIGNMENT.md
│  │           ├─ HANDOFF.md
│  │           ├─ reports/
│  │           │  ├─ SKILL.md
│  │           │  ├─ reports.registry.json
│  │           │  └─ .cache/.gitkeep
│  │           ├─ pending/.gitkeep
│  │           ├─ active/.gitkeep
│  │           ├─ resolved/.gitkeep
│  │           ├─ discontinued/.gitkeep
│  │           └─ archived/.gitkeep
│  ├─ roles/
│  │  ├─ code-reviewer-v1.0/
│  │  └─ security-auditor-v1.0/
│  └─ custom/
│     ├─ java-spring-v1.0/
│     └─ node-typescript-v1.0/
├─ skills/
│  └─ redundant-code-inspection.md
├─ docs/
│  ├─ install.md
│  ├─ report-lifecycle.md
│  ├─ entry-lifecycle.md
│  └─ agent-instructions.md
└─ scripts/
   ├─ install-architect.ps1
   └─ install-architect.sh
```

The `templates/core/architect-v1.0/files/architect/` directory is the source that becomes `architect/` in a target repository.

---

## Template Registry

The protocol repository should include:

```txt
templates/templates.registry.json
```

This registry lets installers and agents discover available templates without guessing paths.

Example:

```json
{
  "schemaVersion": 1,
  "updatedAt": "2026-07-09T00:00:00-04:00",
  "templates": [
    {
      "id": "architect-core",
      "version": "1.0.0",
      "path": "templates/core/architect-v1.0",
      "kind": "complete-template",
      "category": "core",
      "status": "stable",
      "default": true,
      "installsAs": "architect"
    }
  ]
}
```

Keep the registry valid JSON.

Do not store full template content in the registry. Store only metadata and paths.

---

## Template Manifest

Each installable template should include:

```txt
architect.template.json
```

Example complete-template manifest:

```json
{
  "schemaVersion": 1,
  "id": "architect-core",
  "version": "1.0.0",
  "name": "Architect Core",
  "description": "Project-agnostic architect workspace for engineering memory, reports, handoffs, and lifecycle records.",
  "kind": "complete-template",
  "category": "core",
  "installsAs": "architect",
  "sourceRoot": "files/architect",
  "status": "stable",
  "compatibleInstaller": ">=1.0.0",
  "extends": null,
  "requiredFiles": [
    "README.md",
    "PROJECT.md",
    "ASSIGNMENT.md",
    "HANDOFF.md",
    "reports/SKILL.md",
    "reports/reports.registry.json"
  ]
}
```

Example overlay manifest:

```json
{
  "schemaVersion": 1,
  "id": "architect-java-spring",
  "version": "1.0.0",
  "name": "Architect Java/Spring Overlay",
  "description": "Project-specific guidance overlay for Java/Spring repositories.",
  "kind": "overlay",
  "category": "custom",
  "installsAs": "architect",
  "sourceRoot": "files/architect",
  "status": "stable",
  "compatibleInstaller": ">=1.0.0",
  "extends": {
    "id": "architect-core",
    "version": "1.0.0"
  },
  "mergeStrategy": "overlay"
}
```

---

## Install

Until install scripts are finalized, copy the selected template's `files/architect/` directory into the target repository root.

From the protocol repository root:

```bash
cp -R templates/core/architect-v1.0/files/architect ./architect
```

On Windows PowerShell:

```powershell
Copy-Item -Recurse -Force .\templates\core\architect-v1.0\files\architect .\architect
```

After install:

1. Read `architect/README.md`.
2. Fill `architect/PROJECT.md` with project-specific rules.
3. Keep `architect/ASSIGNMENT.md` current during active work.
4. Use `architect/HANDOFF.md` for detailed continuation state.
5. Write audits and inspection outputs under `architect/reports/`.

Full install guidance: [`docs/install.md`](docs/install.md).

---

## Installed Template Provenance

An installed workspace may include:

```txt
architect/.architect-template.json
```

This file records where the installed workspace came from.

Example:

```json
{
  "schemaVersion": 1,
  "installedFrom": {
    "templateId": "architect-core",
    "templateVersion": "1.0.0",
    "sourcePath": "templates/core/architect-v1.0",
    "installedAt": "2026-07-09T00:00:00-04:00"
  },
  "installedAs": "architect",
  "overlays": []
}
```

This enables future upgrade, migration, audit, and drift-check tooling.

---

## Agent Instruction

Before starting multi-step implementation, inspection, or refactor work:

1. Ensure the repository has an `architect/` directory.
2. If missing, install the selected Architect Protocol template as `architect/`.
3. Read `architect/README.md`.
4. Read `architect/PROJECT.md` if present.
5. Read `architect/ASSIGNMENT.md` and `architect/HANDOFF.md` when resuming work.
6. Use `architect/reports/` for audits, scans, and evidence snapshots.
7. Promote report findings into `pending/` or `active/` before implementation.
8. Do not rely on chat history as the only durable project state.

Full agent guidance: [`docs/agent-instructions.md`](docs/agent-instructions.md).

---

## Core Concepts

| Concept | Purpose |
|---|---|
| `ASSIGNMENT.md` | Compact current execution card. Read first. |
| `HANDOFF.md` | Detailed continuation ledger. Read second. |
| `PROJECT.md` | Project-specific adapter rules. |
| `reports/` | Evidence snapshots from audits, scans, and inspections. |
| `pending/` | Known work not currently being implemented. |
| `active/` | Work currently being investigated, designed, or implemented. |
| `resolved/` | Completed work. |
| `discontinued/` | Valid work intentionally stopped before completion. |
| `archived/` | Stale, obsolete, rejected, or historical records. |

---

## Report Workflow

Reports are evidence records. They do not automatically authorize implementation.

Typical flow:

```txt
architect/reports/<report-id>.md
  -> reports.registry.json status: reported
  -> pending/ or active/ entry created when work is accepted
  -> execution entry reaches resolved/, discontinued/, or archived/
  -> report copied into terminal entry
  -> root report moved to reports/.cache/ after all related work is terminal
  -> report registry node removed
```

See [`docs/report-lifecycle.md`](docs/report-lifecycle.md).

---

## Entry Workflow

Typical flow:

```txt
pending -> active -> resolved
```

Alternative flows:

```txt
pending -> discontinued
pending -> archived
active -> blocked -> active -> resolved
active -> discontinued
resolved -> active
resolved -> archived
```

See [`docs/entry-lifecycle.md`](docs/entry-lifecycle.md).

---

## Skills

The core template includes a generic redundant/unnecessary code inspection skill:

```txt
architect/reports/SKILL.md
```

The canonical source copy is also available at:

```txt
skills/redundant-code-inspection.md
```

This skill is project-agnostic. It instructs an agent to inspect first, write a timestamped report, update `reports.registry.json`, and avoid implementation until findings are promoted into architect entries.

---

## Project-Specific Rules

Do not hardcode one project’s language, build system, framework, command names, or product architecture into the base protocol.

Put local conventions in:

```txt
architect/PROJECT.md
```

Examples:

- test commands
- build commands
- generated files
- framework registration paths
- plugin loading behavior
- public API boundaries
- security-sensitive areas
- files agents should not touch

---

## Versioning Guidance

Use semantic versions for templates.

Examples:

```txt
architect-v1.0
architect-v1.1
architect-v2.0
```

Patch-level changes that do not affect installed structure may be tracked in `architect.template.json` and `CHANGELOG.md` without renaming the source folder.

Breaking changes should use a new major template version.

---

## License

MIT. See [`LICENSE`](LICENSE).
