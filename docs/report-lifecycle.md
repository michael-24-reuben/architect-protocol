# Report Lifecycle

Reports are evidence snapshots created by inspections, audits, scans, or structured analysis.

A report is not the same as an implementation task. A report may lead to one or more `pending/` or `active/` architect entries, but it should not directly replace them.

---

## When To Create A Report

Create a report when work produces findings that should be preserved before implementation begins.

Examples:

- redundant-code inspections
- dependency scans
- security audits
- configuration drift reviews
- architecture consistency checks
- performance investigations
- generated-code reviews
- test coverage audits

---

## Report File Naming

Reports should be timestamped.

Pattern:

```txt
architect/reports/<kind>-YYYY-MM-DD-HHmmss.md
```

Example:

```txt
architect/reports/redundant-code-inspection-2026-05-28-160820.md
```

The timestamp should represent report creation time.

---

## Registry

Every live report should be tracked in:

```txt
architect/reports/reports.registry.json
```

Minimum registry shape:

```json
{
  "schemaVersion": 1,
  "updatedAt": null,
  "reports": []
}
```

The registry should track:

- report ID
- report kind
- title
- path
- status
- created and updated timestamps
- summary counters
- related architect entries
- supersession relationships
- lifecycle events

Keep the file valid JSON.

Do not put Markdown, comments, trailing commas, or full report bodies in the registry.

---

## Report Status Values

Allowed report statuses:

```txt
reported
triaged
promoted_pending
promoted_active
linked_existing
blocked
resolved
archived
superseded
```

---

## Report Event Types

Recommended event types:

```txt
REPORT_CREATED
REPORT_UPDATED
REPORT_TRIAGED
REPORT_SUPERSEDED
REPORT_ARCHIVED
REPORT_PROMOTED_TO_PENDING
REPORT_PROMOTED_TO_ACTIVE
REPORT_LINKED_TO_EXISTING_ARCHITECT
ARCHITECT_CREATED_PENDING
ARCHITECT_CREATED_ACTIVE
ARCHITECT_MOVED_TO_ACTIVE
ARCHITECT_BLOCKED
ARCHITECT_RESOLVED
ARCHITECT_DISCONTINUED
ARCHITECT_ARCHIVED
REPORT_COPIED_TO_TERMINAL_ENTRY
REPORT_COPIED_TO_RESOLUTION
REGISTRY_AUDITED
```

`REPORT_COPIED_TO_RESOLUTION` may be kept for backward compatibility, but `REPORT_COPIED_TO_TERMINAL_ENTRY` is preferred when the terminal entry may be `resolved/`, `discontinued/`, or `archived/`.

---

## Creating A Report

When an inspection, audit, or scan produces findings:

1. Create a timestamped Markdown report under `architect/reports/`.
2. Create or update `architect/reports/reports.registry.json`.
3. Add a `REPORT_CREATED` or `REPORT_UPDATED` event.
4. Keep the report sanitized according to the repository’s safety rules.
5. Do not implement changes from the report in the same pass unless explicitly requested.

---

## Promoting A Report

When a report finding becomes planned work:

1. Create an entry under `pending/` unless work begins immediately.
2. Create an entry under `active/` if implementation begins immediately.
3. Add normal architect files such as:
   - `meta.json`
   - `brief.md`
   - `todo.md`
   - `context.md`
4. Add `plan.md` when staged implementation is needed.
5. Add the report ID to the architect entry `meta.json` under `sourceReports`.
6. Add the architect entry ID to the report registry item under `relatedArchitectEntries`.
7. Append registry events such as:
   - `REPORT_PROMOTED_TO_PENDING`
   - `ARCHITECT_CREATED_PENDING`
   - `REPORT_PROMOTED_TO_ACTIVE`
   - `ARCHITECT_CREATED_ACTIVE`

---

## Resolving Report-Backed Work

When all or part of a report-backed entry reaches a terminal state:

1. Move the architect entry to `resolved/`, `discontinued/`, or `archived/`.
2. Finalize the terminal entry’s appropriate files.
3. Copy the source report into the terminal entry folder.
4. Name the copied report using the report timestamp:

```txt
architect/resolved/YYYY-MM-DD-short-title/report-YYYY-MM-DD-HHmmss.md
architect/discontinued/YYYY-MM-DD-short-title/report-YYYY-MM-DD-HHmmss.md
architect/archived/YYYY-MM-DD-short-title/report-YYYY-MM-DD-HHmmss.md
```

5. Append events while the report remains live in `architect/reports/`.
6. If any related architect entry is still `pending/`, `active/`, or blocked, keep the root report file and registry node in place.
7. If every related architect entry is terminal:
   - verify the report has been copied into every terminal entry that needs the evidence
   - move `architect/reports/<report-id>.md` to `architect/reports/.cache/<report-id>.md`
   - remove the report object from `reports.registry.json`
   - refresh the registry `updatedAt` timestamp

The terminal entry copy is the primary historical record. The `.cache/` file is an archival fallback for the original root report.

---

## Superseding Reports

Use supersession when a newer report replaces an older report for the same inspection scope.

Update the old report item:

```json
{
  "status": "superseded",
  "supersededBy": "new-report-id"
}
```

Update the new report item:

```json
{
  "supersedes": ["old-report-id"]
}
```

Add `REPORT_SUPERSEDED` events to both relevant report records.

---

## Finalization Rule

Do not leave finalized root report files in `architect/reports/`.

When all related work is terminal, root reports should move to:

```txt
architect/reports/.cache/
```

and the finalized report node should be removed from:

```txt
architect/reports/reports.registry.json
```
