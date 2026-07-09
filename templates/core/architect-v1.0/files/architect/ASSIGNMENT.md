# Architect Assignment Schema

`architect/ASSIGNMENT.md` is the **current execution card**.

Read this file first when resuming repository work. It should be complete enough to start safely, but it must stay operational and compact. It should not become a second copy of `architect/HANDOFF.md`.

Use this file to answer:

```txt
What is active right now?
What exact step should happen next?
What files or areas are in scope?
What must not be touched?
What is the minimum verification baseline?
```

Do not use this file for:

```txt
full historical ledger details
long rationale
full dirty worktree diagnostics
complete test history
complete file-change history
terminal lifecycle records
```

Those belong in `architect/HANDOFF.md` or in the active/resolved/discontinued/archived architect entry.

---

## Update Contract

Update this file at the end of every meaningful run.

A meaningful run includes:

- implementation work
- investigation work
- verification-only work
- blocked work
- partial completion
- objective activation
- objective resolution
- objective discontinuation
- objective archival

When there is an active objective, keep this file action-oriented.

When there is **no active objective**, use the idle/terminal schema near the end of this file and avoid carrying over stale run details.

---

## Duplication Boundary

`ASSIGNMENT.md` may duplicate small operational facts from `HANDOFF.md`, but only when the next agent needs those facts before making the first edit.

Use this split:

| Information | `ASSIGNMENT.md` | `HANDOFF.md` |
|---|---|---|
| Current objective ID/title/status | yes | yes |
| Exact next action | yes, short | yes, with boundary/rationale |
| Active files to edit next | yes | yes, with dependencies |
| Areas not to touch | yes | yes, with reason |
| Minimum verification commands | yes | yes, with setup/history |
| Last run result | short | detailed |
| Full files changed by previous run | no, unless needed for next edit | yes |
| Dirty worktree details | only immediate warnings | yes |
| Long decision rationale | no | yes |
| Risk mitigations | short | yes |
| Resume commands | no, except minimum verification | yes |

---

# Architect Assignment

## Assignment Status

```yaml
assignmentStatus: idle | pending | active | blocked | resolved | discontinued | archived
lastUpdatedAt: YYYY-MM-DDTHH:mm:ss-04:00
updatedBy: human | agent-name
currentBranch: <branch-name>
expectedBranch: <branch-name>
```

Field rules:

- `assignmentStatus` describes the root assignment state, not only the lifecycle folder state.
- Use `idle` when no current assignment is active.
- Use `active` when work should continue from this file.
- Use `blocked` when work cannot continue without an external decision, missing access, missing data, or failed prerequisite.
- Use `resolved`, `discontinued`, or `archived` only briefly during closeout. After closeout, prefer `idle` unless a new assignment is immediately queued.
- `lastUpdatedAt` must be an ISO-8601 timestamp with timezone offset.
- `currentBranch` is the branch observed during the last update.
- `expectedBranch` is the branch the next agent should remain on unless instructed otherwise.

Template:

```md
## Assignment Status
- assignmentStatus:
- lastUpdatedAt:
- updatedBy:
- currentBranch:
- expectedBranch:
```

---

## Current Objective

```yaml
objectiveId: YYYY-MM-DD-short-kebab-title
objectiveTitle: <human-readable title>
objectiveStatus: pending | active | blocked | resolved | discontinued | archived
primaryEntry: architect/<status>/<objectiveId>
```

Field rules:

- `objectiveId` must match the architect entry folder name when available.
- `objectiveStatus` must match the lifecycle state of the primary architect entry.
- `primaryEntry` must point to the authoritative lifecycle folder.
- If no objective is active, use the idle/terminal schema instead of leaving stale objective data here.

Template:

```md
## Current Objective
- objectiveId:
- objectiveTitle:
- objectiveStatus:
- primaryEntry:
- goal:
- completedSlice:
- currentSlice:
- nextSlice:
- completionCriteria:
```

Use:

- `goal` for the current objective’s concise purpose.
- `completedSlice` for the last completed stage.
- `currentSlice` for the slice currently in progress.
- `nextSlice` for the next planned slice.
- `completionCriteria` for the condition that makes the current objective done.

Keep each item short. Detailed scope belongs in `HANDOFF.md` and the architect entry.

---

## Current Architect Entries

Use this section to point to the relevant lifecycle records. Do not summarize full entries here.

Template:

```md
## Current Architect Entries
- primary:
- active:
- pendingFollowUps:
- recentlyVerifiedResolved:
- related:
```

Field rules:

- `primary` is the single most important entry for the next action.
- `active` is the active lifecycle path if different from `primary`.
- `pendingFollowUps` should list only follow-ups that affect the current next action.
- `recentlyVerifiedResolved` should list only recently checked resolved entries relevant to the current objective.
- `related` should stay short. Full relationship reasoning belongs in `HANDOFF.md` or `meta.json`.

---

## Operational Boundaries

This section is required. It prevents accidental damage before the next edit.

Template:

```md
## Operational Boundaries
- shouldNotTouch:
- mustPreserve:
- blockedBy:
- immediateRisks:
- requiredBeforeEditing:
```

Field rules:

- `shouldNotTouch` names files, directories, branches, generated outputs, runtime data, secrets, or user work that must not be modified.
- `mustPreserve` names dirty work, untracked files, local state, or generated evidence that should remain intact.
- `blockedBy` should be `none` unless the assignment is blocked.
- `immediateRisks` should include only risks that affect the next action.
- `requiredBeforeEditing` should name branch checks, build checks, file reads, or user decisions required before editing.

---

## Current Work Scope

Use this section for files that are active for the next step, not for every file changed historically.

Template:

```md
## Current Work Scope

| File / Area | State | Why It Matters For Next Action |
|---|---|---|
|  |  |  |
```

Allowed states:

```txt
planned
active
partially-complete
needs-review
needs-verification
blocked
do-not-touch
none
```

Rules:

- List files likely to be edited, reviewed, or verified next.
- Do not list every file changed by the last run unless each affects the next action.
- If the assignment is idle, use one row: `none | n/a | No active assignment`.

---

## Last Run Summary

Keep this compact. It should be enough to orient the next agent before reading `HANDOFF.md`.

Template:

```md
## Last Run Summary
- runEndedAt:
- outcome:
- workCompleted:
- workPartiallyCompleted:
- verificationSummary:
- commitCreated:
```

Field rules:

- `outcome` should be one of: `completed`, `partially-completed`, `blocked`, `failed`, `verification-only`, `no-op`.
- `workCompleted` should be one short sentence or a short comma-separated list.
- `workPartiallyCompleted` should be `none` unless there is unfinished in-scope work.
- `verificationSummary` should summarize test result, not paste logs.
- `commitCreated` should be `yes`, `no`, or `n/a`.

Full command output, setup caveats, and test history belong in `HANDOFF.md`.

---

## Immediate Decisions

Only include decisions that affect the next action.

Template:

```md
## Immediate Decisions
- Decision:
  - Effect On Next Action:
```

Rules:

- Do not record every historical design decision here.
- Move long rationale to `HANDOFF.md`, `context.md`, `assessment.md`, or `summary.md`.

If none:

```md
## Immediate Decisions
- none
```

---

## Blockers

Template:

```md
## Blockers
- none
```

Blocked template:

```md
## Blockers
- Blocker:
  - Impact:
  - Required Resolution:
  - Recorded In:
```

Rules:

- If this section is not `none`, `assignmentStatus` should usually be `blocked`.
- Detailed blocker history belongs in `HANDOFF.md` and `blockers.md`.

---

## Immediate Risks

Template:

```md
## Immediate Risks
- Risk:
  - Next-Agent Handling:
```

Rules:

- Include only risks that the next agent must account for immediately.
- Detailed mitigation belongs in `HANDOFF.md`.

If none:

```md
## Immediate Risks
- none
```

---

## Next Action

This section is required.

Template:

```md
## Next Action
<One precise action. Include the boundary.>
```

Rules:

- Use one action, not a broad plan.
- If multiple actions are needed, identify the first safe action.
- If blocked, state the required unblock step.
- If idle, state that there is no active assignment and a new architect entry should be created for follow-up work.
- Do not say “continue from chat.” The action must be durable without chat history.

Good:

```md
## Next Action
Run the verification baseline on the current branch, then update the active entry verification notes if the test result changed.
```

Bad:

```md
## Next Action
Continue working on it.
```

---

## Verification Baseline

This section contains the minimum commands needed for the next slice.

Template:

````md
## Verification Baseline

```bash
# minimum commands needed to verify the next slice
```
````

Rules:

- Keep this short.
- Put setup notes, environment caveats, previous failures, and alternate commands in `HANDOFF.md`.
- Use commands that are safe for the next agent to run.
- Do not include destructive commands here.

---

# Idle / Terminal Assignment Schema

Use this form when the previous objective is terminal and no new work is active.

```md
# Architect Assignment

## Assignment Status
- assignmentStatus: idle
- lastUpdatedAt:
- updatedBy:
- currentBranch:
- expectedBranch:

## Last Terminal Objective
- objectiveId:
- objectiveTitle:
- objectiveStatus: resolved | discontinued | archived
- terminalEntry:
- detailedHandoff: `architect/HANDOFF.md`

## Operational Boundaries
- shouldNotTouch:
- mustPreserve:
- immediateRisks:

## Current Work Scope

| File / Area | State | Why It Matters For Next Action |
|---|---|---|
| none | n/a | No active assignment. |

## Next Action
No active assignment. Create a new architect entry for any follow-up work before editing implementation files.

## Verification Baseline

```bash
# optional: minimum repository health check, if one is known
```
```

Idle/terminal rules:

- Do not keep stale active files.
- Do not keep a full historical changed-files table.
- Do not keep full decisions, full risks, or full verification history.
- Keep a pointer to `HANDOFF.md` and the terminal lifecycle entry.
- Preserve `shouldNotTouch` only if it remains relevant to future work.
