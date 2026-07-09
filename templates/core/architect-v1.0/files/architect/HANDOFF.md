# Assignment Handoff Schema

`architect/HANDOFF.md` is the **persistent assignment ledger**.

Read this file after `architect/ASSIGNMENT.md` when the next action depends on prior work, dirty worktree state, verification setup, risks, blockers, or implementation history.

Use this file to answer:

```txt
What happened before?
What changed?
What was intentionally preserved?
What decisions were made and why?
How was work verified?
What remains risky or incomplete?
How can a future agent safely resume?
```

This file may be longer than `ASSIGNMENT.md`, but it should remain structured and scannable. It should summarize and point to architect entries rather than paste full lifecycle records into the root handoff.

---

## Update Contract

Update this file at the end of every meaningful run when any of the following changes:

- objective state
- implementation state
- dirty worktree state
- active or related architect entries
- blocker state
- risk state
- verification setup
- next safe action
- commit state
- resume commands

Unlike `ASSIGNMENT.md`, this file may retain detailed historical context from the last meaningful run.

---

## Duplication Boundary

`HANDOFF.md` may repeat key status fields from `ASSIGNMENT.md`, but it should provide the detail that `ASSIGNMENT.md` intentionally omits.

Use this split:

| Information | `ASSIGNMENT.md` | `HANDOFF.md` |
|---|---|---|
| Current objective | short | detailed |
| Exact next action | short | with rationale and boundary |
| Dirty worktree | immediate warning only | full preservation notes |
| Files changed | only active/next-scope files | full changed-file ledger |
| Decisions | only next-action decisions | full decision and rationale |
| Risks | immediate risks | full risks and mitigations |
| Verification | minimum baseline | setup, history, commands, result detail |
| Resume commands | usually no | yes |

---

# Assignment Handoff

## Assignment Status

Template:

```md
## Assignment Status
- assignmentStatus:
- lastUpdatedAt:
- updatedBy:
- currentBranch:
- expectedBranch:
- objectiveId:
- objectiveTitle:
- objectiveStatus:
```

Field rules:

- `assignmentStatus` describes the root handoff state.
- `objectiveStatus` must match the lifecycle state of the primary architect entry.
- For terminal objectives, retain the terminal status here even if `ASSIGNMENT.md` is collapsed to `idle`.
- Use ISO-8601 timestamps with timezone offsets.

Allowed status values:

```txt
idle
pending
active
blocked
resolved
discontinued
archived
```

---

## Current Architect Entries

Template:

```md
## Current Architect Entries
- primary:
- active:
- pending:
- lastVerifiedCompleted:
- pendingFollowUps:
- related:
- blockedBy:
- shouldNotTouch:
```

Field rules:

- `primary` is the authoritative architect entry for the current or last objective.
- `active` should be populated only when there is currently active work.
- `pending` should list pending entries that directly affect resumption.
- `lastVerifiedCompleted` should list terminal entries verified during the last run.
- `pendingFollowUps` should list known follow-ups that are not part of the current scope.
- `related` may include parent/child entries, dependent objectives, source reports, or external design records.
- `blockedBy` should point to a blocker file, user decision, missing input, or `none`.
- `shouldNotTouch` should include any protected files, runtime data, unrelated dirty work, secrets, generated data, or external state.

---

## Objective Scope

Template:

```md
## Objective Scope
- goal:
- scope:
- nonGoals:
- completionCriteria:
- currentLifecycleState:
```

Field rules:

- `goal` is the concise objective.
- `scope` states what the objective covers.
- `nonGoals` states explicit exclusions.
- `completionCriteria` states how done is recognized.
- `currentLifecycleState` should explain whether this is pending, active, blocked, terminal, or idle.

---

## Last Run Summary

Template:

```md
## Last Run Summary
- runStartedAt:
- runEndedAt:
- outcome:
- workCompleted:
- workPartiallyCompleted:
- workNotStarted:
- testsRun:
- testResult:
- verificationSetup:
- commitCreated:
- commitHash:
```

Field rules:

- `outcome` should be one of: `completed`, `partially-completed`, `blocked`, `failed`, `verification-only`, `no-op`.
- `workCompleted` should be a detailed but scannable summary.
- `workPartiallyCompleted` should name partial work and why it remains partial.
- `workNotStarted` should name planned work that was intentionally not started.
- `testsRun` should list exact commands.
- `testResult` should include pass/fail/skip and relevant counts when known.
- `verificationSetup` should capture environment assumptions, ports, fixtures, test data, mocks, local services, or command-local workarounds.
- `commitCreated` should be `yes`, `no`, or `n/a`.
- `commitHash` should be `n/a` unless a commit was actually created.

---

## Files Changed By This Run

Template:

```md
## Files Changed By This Run

| File | State | Reason | Verification |
|---|---|---|---|
|  |  |  |  |
```

Allowed states:

```txt
added
updated
moved
deleted
renamed
generated
resolved
preserved
not-touched
```

Rules:

- This table is the full changed-file ledger for the last meaningful run.
- Include generated or moved lifecycle files when they matter to future resumption.
- Include verification evidence per file or group when useful.
- If no files changed, state `none`.

No-change template:

```md
## Files Changed By This Run

| File | State | Reason | Verification |
|---|---|---|---|
| none | n/a | No files were changed during this run. | n/a |
```

---

## Existing Dirty Work Preserved

Template:

```md
## Existing Dirty Work Preserved

| Area | State | Handling | Reason |
|---|---|---|---|
|  |  |  |  |
```

Use this section for:

- unrelated modified files
- untracked runtime output
- generated local data
- local smoke-test artifacts
- work from another objective
- user-created files
- files intentionally not inspected
- files intentionally not cleaned

Rules:

- Do not silently clean or overwrite dirty work.
- Record whether the area was inspected, ignored, preserved, or explicitly excluded.
- If no dirty work existed or was observed, state that.

---

## Unfinished Files

Template:

```md
## Unfinished Files

| File | State | Remaining Work | Safe Next Action |
|---|---|---|---|
|  |  |  |  |
```

Allowed states:

```txt
not-started
partially-complete
needs-review
needs-test
blocked
deferred
none
```

Rules:

- Include files that require future edits or verification.
- Do not list resolved files unless they still require follow-up.
- If no unfinished files remain, use `none`.

---

## Next Files To Touch

Template:

```md
## Next Files To Touch

| File | Planned Change | Depends On | Boundary |
|---|---|---|---|
|  |  |  |  |
```

Rules:

- Use this section only when there is active or pending continuation work.
- For terminal/idle state, either omit this section or use a `none` row.
- `Boundary` should specify what not to change while editing that file.

---

## Decisions Made

Template:

```md
## Decisions Made
- Decision:
  - Rationale:
  - Alternatives Considered:
  - Consequence:
  - Recorded In:
```

Rules:

- Include decisions that affect future implementation or interpretation.
- Do not hide important decisions only in chat.
- If the decision belongs in a lifecycle entry, include the path under `Recorded In`.
- If a decision was tentative, label it as tentative.

If none:

```md
## Decisions Made
- none
```

---

## Blockers

Template:

```md
## Blockers
- Blocker:
  - Impact:
  - Required Resolution:
  - Owner:
  - Recorded In:
```

Rules:

- If there are blockers, the root `assignmentStatus` should usually be `blocked`.
- Include exact missing input, failed prerequisite, missing access, dependency, or user decision.
- Include safe alternatives if available.

If none:

```md
## Blockers
- none
```

---

## Risks

Template:

```md
## Risks
- Risk:
  - Impact:
  - Mitigation:
  - Follow-Up:
```

Rules:

- Include unresolved technical, workflow, data-loss, security, verification, or deployment risks.
- Pair each risk with a mitigation.
- If the risk should become its own architect entry, name the planned follow-up.

If none:

```md
## Risks
- none
```

---

## Verification Details

Use this section for detailed verification setup and results. `ASSIGNMENT.md` should only keep the minimum baseline.

Template:

````md
## Verification Details

### Commands Run

```bash
# exact commands run during the last meaningful run
```

### Result

- status:
- summary:
- failures:
- skipped:
- environmentNotes:

### Manual Checks

- Check:

### Known Verification Gaps

- Gap:
  - Reason:
  - Safe Follow-Up:
````

Rules:

- Record exact commands when known.
- Include parser checks, build checks, unit tests, smoke tests, manual checks, and skipped checks.
- If a check was not run, say so and explain why.
- Do not claim live verification if only syntax or static checks were performed.

---

## Repository State

Template:

```md
## Repository State
- gitStatusSummary:
- branch:
- safeDirectoryRequired:
- untrackedFiles:
- modifiedFiles:
- stagedFiles:
- commitCreated:
- commitHash:
```

Rules:

- Use this section to capture repo state that affects resumption.
- Include safe-directory workarounds, branch mismatch, untracked runtime data, or intentionally preserved local files.
- Do not include secrets or private tokens.

---

## Local Setup / Environment Notes

Template:

```md
## Local Setup / Environment Notes
- os:
- shell:
- javaVersion:
- nodeVersion:
- requiredServices:
- ports:
- environmentVariables:
- localPaths:
- setupCaveats:
```

Rules:

- Include only details needed to resume or verify work.
- Do not include secret values. Use variable names only.
- Prefer project-relative paths unless an absolute path is required for a local workaround.

If not needed:

```md
## Local Setup / Environment Notes
- none
```

---

## Next Action

Template:

```md
## Next Action
<Describe the next safest implementation, investigation, or verification step and the boundary it must stay within.>
```

Rules:

- This may be more detailed than the `ASSIGNMENT.md` next action.
- Include why the action is safe.
- Include what must not be touched.
- If no active work remains, state that a new architect entry must be created before implementation changes.

---

## Resume Commands

Template:

````md
## Resume Commands

```bash
# commands needed to re-establish context
# commands needed to rerun verification
```
````

Rules:

- Include read commands for key docs if helpful.
- Include branch/status checks.
- Include verification commands.
- Avoid destructive commands.
- Do not include commands that require secrets unless they are expressed with environment variables.

---

## Handoff Integrity Checklist

Use this checklist before stopping work.

Template:

```md
## Handoff Integrity Checklist
- [ ] `ASSIGNMENT.md` points to the current or terminal objective.
- [ ] `ASSIGNMENT.md` has exactly one clear next action or states idle.
- [ ] `HANDOFF.md` records detailed state needed to resume.
- [ ] Dirty worktree areas are recorded or explicitly marked not observed.
- [ ] Blockers are recorded or marked none.
- [ ] Risks have mitigations or follow-up paths.
- [ ] Verification commands and results are recorded.
- [ ] Commit state is recorded.
- [ ] No secrets or private tokens are included.
```

---

# Terminal / Idle Handoff Schema

Use this form when the objective is resolved, discontinued, archived, or no active work remains.

```md
# Assignment Handoff

## Assignment Status
- assignmentStatus: resolved | discontinued | archived | idle
- lastUpdatedAt:
- updatedBy:
- currentBranch:
- expectedBranch:
- objectiveId:
- objectiveTitle:
- objectiveStatus:

## Current Architect Entries
- primary:
- terminalEntry:
- related:
- pendingFollowUps:
- blockedBy:
- shouldNotTouch:

## Objective Scope
- goal:
- scope:
- nonGoals:
- completionCriteria:
- currentLifecycleState:

## Last Run Summary
- runEndedAt:
- outcome:
- workCompleted:
- workPartiallyCompleted:
- testsRun:
- testResult:
- verificationSetup:
- commitCreated:
- commitHash:

## Files Changed By This Run

| File | State | Reason | Verification |
|---|---|---|---|
|  |  |  |  |

## Existing Dirty Work Preserved

| Area | State | Handling | Reason |
|---|---|---|---|
|  |  |  |  |

## Unfinished Files

| File | State | Remaining Work | Safe Next Action |
|---|---|---|---|
| none | n/a | none for this objective | Create a new architect entry for follow-up work. |

## Decisions Made
- Decision:
  - Rationale:
  - Consequence:
  - Recorded In:

## Blockers
- none

## Risks
- Risk:
  - Impact:
  - Mitigation:
  - Follow-Up:

## Verification Details

### Commands Run

```bash
# exact commands run
```

### Result

- status:
- summary:
- failures:
- skipped:
- environmentNotes:

## Repository State
- gitStatusSummary:
- branch:
- safeDirectoryRequired:
- untrackedFiles:
- modifiedFiles:
- stagedFiles:
- commitCreated:
- commitHash:

## Next Action
No next action is required for this objective. Create a new architect entry for any follow-up hardening, deployment, refactor, or investigation work.

## Resume Commands

```bash
# commands needed to inspect the terminal record or rerun verification
```

## Handoff Integrity Checklist
- [ ] Terminal objective path is recorded.
- [ ] Final verification is recorded.
- [ ] Remaining risks are listed.
- [ ] Dirty worktree handling is recorded.
- [ ] `ASSIGNMENT.md` is collapsed to idle/terminal mode.
```

Terminal/idle rules:

- Keep detailed closeout information here.
- Keep `ASSIGNMENT.md` minimal and pointer-based.
- Do not leave stale active files in `ASSIGNMENT.md`.
- Do not claim there is no next action if unresolved blockers or unfinished files remain.
