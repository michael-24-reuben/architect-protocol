# Agent Instructions

These instructions are for AI coding agents, review agents, and human operators using Architect Protocol inside a target repository.

---

## Prime Directive

Do not rely on chat history as the only durable project state.

When work is meaningful, multi-step, risky, blocked, partially completed, or likely to resume later, write the state into `architect/`.

---

## Startup Procedure

Before beginning work in a repository:

1. Check whether `architect/` exists.
2. If it does not exist, ask whether to install Architect Protocol or install it if the user already requested it.
3. Read `architect/README.md`.
4. Read `architect/PROJECT.md` if present.
5. For resumed work, read:
   - `architect/ASSIGNMENT.md`
   - `architect/HANDOFF.md`
   - the primary active architect entry referenced by those files
6. Check the current branch.
7. Check worktree status.
8. Preserve unrelated dirty work.
9. Respect every `shouldNotTouch` boundary.

---

## During Work

Use `architect/ASSIGNMENT.md` for the compact current execution card.

Use `architect/HANDOFF.md` for detailed continuation state such as:

- dirty worktree handling
- verification setup
- blockers
- risks
- decisions
- unfinished files
- safe next actions
- resume commands

Use active entry files for durable project work:

```txt
brief.md       stable problem or goal
plan.md        staged implementation/design path
todo.md        active checklist
context.md     supporting background
notes.md       active investigation scratchpad
blockers.md    blocked-state details
```

---

## Reporting Rules

Use `architect/reports/` for inspections, audits, scans, or structured findings.

Reports must be timestamped:

```txt
architect/reports/<kind>-YYYY-MM-DD-HHmmss.md
```

Every live report should be tracked in:

```txt
architect/reports/reports.registry.json
```

Do not implement report findings unless the user explicitly asks or the finding is promoted into a `pending/` or `active/` entry.

---

## Entry Promotion

When report findings become planned work:

1. Create a `pending/` entry unless implementation begins immediately.
2. Create an `active/` entry if implementation begins immediately.
3. Add `meta.json`, `brief.md`, `todo.md`, and `context.md`.
4. Add `plan.md` for staged implementation.
5. Link the source report through `sourceReports`.
6. Update `reports.registry.json`.

---

## Closing A Work Run

At the end of every meaningful run, even if blocked or partially complete:

1. Update the active architect entry.
2. Update `architect/HANDOFF.md`.
3. Update `architect/ASSIGNMENT.md`.
4. Record verification commands and results.
5. Record whether a commit was created.
6. Record the next safest action.

Update order:

```txt
active architect entry
architect/HANDOFF.md
architect/ASSIGNMENT.md
```

---

## Safety Rules

- Do not overwrite active handoff files without preserving useful state.
- Do not delete reports without finalizing the report lifecycle.
- Do not remove public API without explicit approval.
- Do not remove framework-registered, reflection-used, generated, or dynamically loaded code without proof.
- Do not mix unrelated changes into one architect entry.
- Prefer small follow-up entries over broad unstructured cleanup.
- Keep JSON files parseable.
- Keep Markdown files scannable.

---

## Project-Specific Rules

Use `architect/PROJECT.md` for local rules.

Examples:

- build/test/lint commands
- generated directories
- plugin loading behavior
- framework-specific registration paths
- release process
- deployment process
- public API boundaries
- files to avoid touching
- security-sensitive areas

Do not place project-specific assumptions in the base protocol unless the repository intentionally forks the protocol.

---

## Minimal Agent Prompt

Use this instruction when asking an agent to work inside a repository using Architect Protocol:

```txt
Before making changes, read architect/README.md and architect/PROJECT.md if present. If resuming work, read architect/ASSIGNMENT.md, architect/HANDOFF.md, and the primary active entry. Preserve unrelated dirty files. Record meaningful work in architect/. Do not rely on chat history as the only handoff record.
```
