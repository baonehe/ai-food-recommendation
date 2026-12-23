# upgrade-react-query

> [!SUCCESS] Agreed
> Created `2026-12-23` · Updated `2026-12-23` · Kind `upgrade`

## What the client asked for

> upgrade @tanstack/react-query in the frontend and ruff in the backend to their latest versions. The base branch is dev.

## What this actually means

Move the frontend's data-fetching library to its latest release as routine maintenance, so that a user of the app sees no difference. No bug, vulnerability, or wanted feature is behind the request.

This task covers the first of the two packages in the request. The other one is a later task.

## Affected users and systems

- Visitors of the app, who see the schema version on the home page and the database status footer on every page, and should notice nothing
- The frontend in `apps/frontend`, with its manifest, its lockfile, and its tests
- The `ci` workflow, which installs from the lockfile

## Constraints

- C1: The work starts from `dev` and merges back into `dev`.
- C2: No test is deleted, skipped, or loosened. A test may change only where the new version renames or moves something the test imports, and it keeps every assertion.
- C3: In `apps/frontend/package-lock.json`, only `@tanstack/react-query` and the `@tanstack` packages it depends on change version. When the new version needs any other package to move, such as `react`, the work stops and the project owner decides.
- C4: The task stays within the `Max files per task: 15` limit of `wiki/CONVENTIONS.md`.

## Acceptance criteria

- [ ] AC1: The lockfile resolves `@tanstack/react-query` to the target version, and the range in `apps/frontend/package.json` starts at that same version. The target version is the one npm's `latest` tag names when the plan answers Q1, and a release after that does not move it.
- [ ] AC2: `npm ci` in the frontend container exits 0 and prints no peer dependency warning about a `@tanstack` package.
- [ ] AC3: The `check:` line, the `full suite:` line, and the production build `command:` line of `wiki/operations/commands.md` each exit 0 before handover, and the `ci` workflow passes on the pull request.
- [ ] AC4: With the whole stack running, the home page shows `Schema version:` followed by the version, and the footer shows "Cơ sở dữ liệu: hoạt động".
- [ ] AC5: With the page open in a visible tab and never reloaded, the footer changes to "Cơ sở dữ liệu: mất kết nối" within 70 seconds of Postgres stopping, and returns to "Cơ sở dữ liệu: hoạt động" within 70 seconds of Postgres accepting connections again.
- [ ] AC6: With the page open in a visible tab and never reloaded, the footer changes to "Không liên lạc được máy chủ" within 70 seconds of the backend stopping.

## Out of scope

- `ruff` in the backend, which is a later `/baozi-task` that also starts from `dev`
- Any other frontend or backend dependency
- The library's devtools, and any API that only the new version offers
- Code changes that the new version does not force

## Areas of concern

None: no recorded rule or decision was found that conflicts with moving this version.

## Open questions

- Q1: Which exact version does npm's `latest` tag name, and which breaking changes does its changelog list since 5.105.3? The lookup was not permitted during this interview. When the answer is 5.105.3, there is nothing to upgrade and the task closes.

## Questions asked

- Which package goes first, since one task moves one package? `@tanstack/react-query`, then `ruff` in its own task.
- Who asked, and why now? The project owner, as routine maintenance.
- What does done look like? The manifest and the lockfile name the latest version, the checks, the suite, and the build pass with no test loosened, and the home page and the footer behave as before, including the footer's automatic refresh.
- What is not included? `ruff`, other dependencies, devtools, new APIs, and code changes the version does not force.
- Is there a deadline or a constraint? None.
- What is the base branch? `dev`, from the request.
- What is the current version? 5.105.3, from `apps/frontend/package-lock.json`.

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [Commands](../../operations/commands.md)
- [Conventions](../../CONVENTIONS.md)
- [Testing](../../TESTING.md)
- [The database status footer task](../2026-12-22-database-status-footer/requirement.md)
