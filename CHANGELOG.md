# Changelog

All notable changes to Architect Protocol are documented in this file.

This project follows a simple date-based changelog until formal versioning is needed.

---

## Unreleased

### Added

- Initial portable `architect/` workspace template.
- Generic `architect/README.md` protocol document.
- `architect/PROJECT.md` project adapter file.
- Root handoff templates:
  - `architect/ASSIGNMENT.md`
  - `architect/HANDOFF.md`
- Report workflow starter files:
  - `architect/reports/SKILL.md`
  - `architect/reports/reports.registry.json`
  - `architect/reports/.cache/`
- Lifecycle folders:
  - `pending/`
  - `active/`
  - `resolved/`
  - `discontinued/`
  - `archived/`
- Generic redundant/unnecessary code inspection skill.
- Documentation pages for install, report lifecycle, entry lifecycle, and agent instructions.

### Changed

- Removed project-specific assumptions from the architect protocol.
- Standardized report filenames around timestamped IDs.
- Standardized report lifecycle tracking through `reports.registry.json`.
- Added `discontinued/` as a terminal lifecycle folder.

### Planned

- Add finalized PowerShell install script.
- Add finalized Bash install script.
- Add registry validation helper.
- Add optional project adapter examples.
