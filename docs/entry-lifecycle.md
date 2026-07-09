# Entry Lifecycle

Architect entries are execution records. They preserve planned, active, resolved, discontinued, or archived project work.

---

## Lifecycle Folders

| Folder | Meaning |
|---|---|
| `pending/` | Known work not currently being implemented. |
| `active/` | Work currently being investigated, designed, or implemented. |
| `resolved/` | Completed work. |
| `discontinued/` | Valid work intentionally stopped before completion. |
| `archived/` | Stale, obsolete, rejected, or historical records. |

Blocked work is represented by `status: "blocked"` inside an `active/` entry, not by a separate root folder.

---

## Typical Flow

```txt
pending -> active -> resolved
```

Alternative flows:

```txt
pending -> discontinued
pending -> archived
active -> blocked -> active -> resolved
active -> discontinued
active -> archived
resolved -> active
resolved -> archived
```

---

## Creating An Entry

When creating a new entry:

1. Create the folder under `pending/` unless work begins immediately.
2. Add `meta.json`.
3. If created from a report, include `sourceReports` in `meta.json`.
4. Add `brief.md`.
5. Add `todo.md`.
6. Add `context.md` if there is meaningful background.
7. Add `prd.md` or `plan.md` when needed.

Recommended minimum:

```txt
meta.json
brief.md
todo.md
context.md
```

For very small tasks:

```txt
meta.json
brief.md
todo.md
```

---

## Activating An Entry

When work begins:

1. Move the folder from `pending/` to `active/`.
2. Update `meta.json`:
   - `status: "active"`
   - `activatedAt`
   - `updatedAt`
   - append `MOVED_TO_ACTIVE` event
3. Add or update:
   - `plan.md`
   - `todo.md`
   - `notes.md`

---

## Blocking An Entry

When work cannot continue:

1. Keep the folder in `active/` unless the task is deferred or discontinued.
2. Add or update `blockers.md`.
3. Update `meta.json`:
   - `status: "blocked"`
   - `updatedAt`
   - append `BLOCKED` event

Use blockers for:

- missing information
- missing permissions
- unclear expected behavior
- unavailable reproduction data
- user decision required
- dependency not implemented yet

---

## Resolving An Entry

When work is complete:

1. Move the folder to `resolved/`.
2. If the entry came from one or more reports, copy each source report into the resolved folder.
3. Update `meta.json`:
   - `status: "resolved"`
   - `resolvedAt`
   - `updatedAt`
   - append `RESOLVED` event
4. Add or finalize:
   - `assessment.md`
   - `fixes.md`
   - `verification.md`
   - `summary.md`

Resolved records should explain:

- what was reported
- what caused it
- what changed
- how it was verified
- what risks remain

---

## Discontinuing An Entry

Use `discontinued/` when the work was valid but intentionally stopped before completion.

Examples:

- superseded by another design
- rejected after investigation
- paused indefinitely by decision
- no longer aligned with project direction
- cannot continue because a dependency or requirement was removed

When discontinuing:

1. Move the folder to `discontinued/`.
2. Update `meta.json`:
   - `status: "discontinued"`
   - `discontinuedAt`
   - `updatedAt`
   - append `DISCONTINUED` event
3. Add or finalize:
   - `discontinued.md`
   - `summary.md`
4. If sourced from a report, copy the report into the discontinued folder.

`discontinued.md` should explain:

- why the work stopped
- who or what made the decision, if known
- what was completed before stopping
- what remains unfinished
- whether it may be reopened later

---

## Archiving An Entry

Use `archived/` for stale, obsolete, rejected, or historical records that should be preserved but are not active work.

Do not archive completed work by default. Completed work belongs in `resolved/`.

When archiving:

1. Move the folder to `archived/`.
2. Update `meta.json`:
   - `status: "archived"`
   - `archivedAt`
   - `updatedAt`
   - append `ARCHIVED` event
3. Add or update `summary.md`.

---

## Reopening An Entry

When resolved, discontinued, or archived work becomes active again:

1. Move the folder back to `active/`.
2. Update `meta.json`:
   - `status: "active"`
   - `resolvedAt: null` if previously resolved
   - `discontinuedAt: null` if previously discontinued
   - `archivedAt: null` if previously archived
   - `updatedAt`
   - append `REOPENED` event
3. Add new notes to `notes.md`.
4. Preserve old resolution, discontinuation, or archive files unless they are misleading.

---

## Metadata

Every entry should include `meta.json`.

Recommended shape:

```json
{
  "id": "YYYY-MM-DD-short-title",
  "title": "Short Title",
  "status": "pending",
  "createdAt": "YYYY-MM-DDTHH:mm:ssZ",
  "activatedAt": null,
  "resolvedAt": null,
  "discontinuedAt": null,
  "archivedAt": null,
  "updatedAt": "YYYY-MM-DDTHH:mm:ssZ",
  "tags": [],
  "related": [],
  "sourceReports": [],
  "origin": {
    "source": "chat",
    "summary": "Why this entry exists."
  },
  "events": [
    {
      "at": "YYYY-MM-DDTHH:mm:ssZ",
      "type": "CREATED",
      "note": "Entry created."
    }
  ]
}
```

Allowed entry statuses:

```txt
pending
active
blocked
resolved
discontinued
archived
```

Recommended event types:

```txt
CREATED
MOVED_TO_ACTIVE
UPDATED
BLOCKED
UNBLOCKED
RESOLVED
DISCONTINUED
REOPENED
ARCHIVED
RENAMED
LINKED
```

Keep `meta.json` valid JSON.
