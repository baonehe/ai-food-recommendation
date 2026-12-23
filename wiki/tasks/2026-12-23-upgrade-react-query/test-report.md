# Test report for upgrade-react-query

> [!SUCCESS] Pass
> Created `2026-12-23` · Updated `2026-12-23` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `334` · Scope `full`

<!-- `baozi task-advance` writes the status line from state.yml, Pass once the
     run passes. Run it, then record `test passed` or `failed` from the run, not
     from expectation. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     Scope: `full` when the run was the whole suite, `scoped` when it ran only the
     tests of the changed files. The test step of /baozi-build sets it. The kinds
     refactor, fix, perf, visual-parity, upgrade, and migration always run `full`.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. The
     handover step of /baozi-build copies it into the PR text. -->

## Result
<!-- Pass/fail counts. -->

334 passed, 0 failed. The two halves of the command ran at the same time, each as its own command:

- Backend: 295 passed in 126 seconds
- Frontend: 39 passed in 4 files, on `@tanstack/react-query` 5.108.9

`docker compose exec -T frontend npm run build` exited 0 in the same run.

## Cases
<!-- One line per acceptance criterion in requirement.md, in its order, led
     by its id, with the test plan.md's Proof names for it and what this run
     showed:
     - [x] AC1: <criterion> · `<test name>` passed
     - [ ] AC2: <criterion> · `<test name>` failed
     - [ ] AC3: <criterion> · no test
     A drive under Live check counts as a test, named as `<feature> <case>`.
     The steps live in the feature's Driving it section, not here.
     test-gate.sh refuses an id of requirement.md with no line. A requirement
     whose criteria have no ids is checked by the number of lines instead. -->

- [x] AC1: the lockfile and the manifest name the target version · no automated test. The diff against `dev` shows 5.108.9 in both files, and `npm ls` in the container prints 5.108.9 for `@tanstack/react-query` and `@tanstack/query-core`
- [x] AC2: `npm ci` exits 0 with no peer dependency warning about `@tanstack` · no automated test. The container's log since its restart at 07:47 UTC shows `npm ci` finishing, `next dev` starting after it, and no such warning
- [ ] AC3: the check, the full suite, and the production build exit 0, and `ci` passes on the pull request · all three exited 0 locally. `ci` has not run, because no pull request exists yet
- [x] AC4: the home page shows the schema version and the footer shows the database as working · `apps/frontend/src/app/page.test.tsx::shows the schema version that appInfo returns` passed, and the developer's drive passed
- [x] AC5: the footer follows Postgres down and up again within 70 seconds · `apps/frontend/src/app/database-status-footer.test.tsx::keeps the last status during a check and then follows the database down and up again` passed, and the developer's drive measured 59.8 and 59.6 seconds
- [x] AC6: the footer shows the server as unreachable within 70 seconds · `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable after one attempt` passed in its 6 cases, and the developer's drive measured 59.9 seconds

## Failures
<!-- One per failing test: name and error. Empty if none. -->

None

## Baseline
<!-- Only when plan.md's Kind is refactor: the same command run on the base
     ref before any change, as one line `Tests run <n>`. test-gate.sh refuses
     a refactor that runs fewer tests than this. Empty otherwise. -->

## Replaced tests
<!-- Refactor only when the run count falls below Baseline. Copy the approved
     entries from plan.md as evidence of what the run replaced, one per line:
     - path/old.test.ts::case -> path/new.test.ts::case -->

## Base run
<!-- Only when plan.md's Kind is fix: the tests this task added or changed,
     run with the same command on the base commit, as one line `Failed <n>`.
     test-gate.sh refuses a fix whose base run failed nothing, because then
     the new test never caught the bug. Empty otherwise. -->

## Measurement
<!-- Only when plan.md's Kind is perf: the command from plan.md's
     Measurement, run on the base commit and on the branch, as two lines:
     Before `<number>` from `<command>`
     After `<number>` from `<command>`
     test-gate.sh refuses a perf report missing either number, or whose two
     numbers came from different commands. Empty otherwise. -->

## Visual diff
<!-- Only when plan.md's Kind is visual-parity: one line per screen from
     plan.md's Screens, comparing its capture on the base commit with the
     branch, as
     - `<screen>` at <size>: `<n>` differing pixels
     test-gate.sh refuses a report with no line, or with any screen above 0.
     Empty otherwise. -->

## Design diff
<!-- Only when plan.md's Kind is design-parity: one line per screen of
     plan.md's Design, comparing its capture on the branch with its design, as
     - `<screen>` at <size>: matches, capture `design/<file>.png`
     - `<screen>` at <size>: differs, accepted: <what, and the user's reason>, capture `design/<file>.png`
     - `<screen>` at <size>: differs: <what>, capture `design/<file>.png`
     The capture sits in the task folder. test-gate.sh refuses a screen of the
     plan with no line, a line that differs without the user's acceptance, and
     a capture that is not in the task folder. Empty otherwise. -->

## Signals seen
<!-- Only when plan.md's Kind is observability: one line per signal of
     plan.md's Signals, with how this run saw it emitted, as
     - <Log, Metric, Health, or Alert> `<name>`: seen, <the test or the command that showed it>
     test-gate.sh refuses a signal of the plan with no line, and a line that
     does not say seen. Empty otherwise. -->

## Migration
<!-- Only when plan.md's Kind is migration: one line per migration, backfill,
     and down migration run on a database at the base commit's schema with rows
     in it, in the order they ran, as
     - `<command>`: exit `<n>`, rows `<before>` → `<after>`
     test-gate.sh refuses a report with no line, or with a run whose exit is
     not 0. Empty otherwise. -->

## Browser check
<!-- First line `Reached: browser`, `Reached: screenshot`, or
     `Reached: code only`, then one line per page: what was checked and what
     it showed. The live step of /baozi-build says when and how to fill it. Empty otherwise. -->

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. The live step of /baozi-build says how to record a drive, and
     live-check.sh render also lists a failing drive under Failures. Empty otherwise. -->
<!-- live:begin -->
- `home-page` success: pass, exit - against -, evidence `wiki/tasks/2026-12-23-upgrade-react-query/live/drive.log`, commit `46fd598`
- `database-status-footer` success: pass, exit - against -, evidence `wiki/tasks/2026-12-23-upgrade-react-query/live/drive.log`, commit `46fd598`
- `database-status-footer` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-23-upgrade-react-query/live/drive.log`, commit `46fd598`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Plan](plan.md)
- [Requirement](requirement.md)
- [Log of the live drive](live/drive.log)
