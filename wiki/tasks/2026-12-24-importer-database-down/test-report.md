# Test report for importer-database-down

> [!SUCCESS] Pass
> Created `2026-12-24` · Updated `2026-12-24` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `369` · Scope `full`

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

- Backend: 301 passed, 0 failed, after fix round 1
- Frontend: 68 passed, 0 failed
- The two halves of the command ran as two calls. Two earlier attempts at the full command gave no result, because the backend container was down with exit code 137. The cause is not known. The container stayed up through the run counted here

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

- [x] AC1: a database that accepts no connection gives one line, empty stdout, and exit 3 · `test_an_import_without_a_usable_database_fails[stopped]` passed
- [x] AC2: a wrong password or a missing database does the same · `test_an_import_without_a_usable_database_fails[wrong password]` and `[missing database]` passed
- [x] AC3: the line holds no host, port, database name, user, or password · `test_an_import_without_a_usable_database_fails` passed, comparing the whole of stderr
- [x] AC4: a database lost during the read, between the read and the write, or during the write gives the line, exit 3, and an unchanged catalog · `test_an_import_that_loses_the_database_writes_nothing` passed in its three cases, and `test_an_import_whose_pooler_loses_the_database_writes_nothing`, which Proof does not name, passed for a loss reported by a simulated pooler
- [x] AC5: an invalid row is still printed with exit 1 while the database is down · `test_an_invalid_file_is_reported_with_the_database_down` passed
- [x] AC6: a lock wait or an older schema still fails with the same error as before · `test_an_import_blocked_by_a_lock_writes_nothing` and `test_an_import_into_an_older_database_fails` passed

## Failures
<!-- One per failing test: name and error. Empty if none. -->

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

Failed 7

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
- `import` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-24-importer-database-down/live/import-failure-3.log`, commit `a4d6a71` · before: fail, evidence `wiki/tasks/2026-12-24-importer-database-down/live/import-failure-2.log`, commit `a4d6a71`
- `import` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-24-importer-database-down/live/import-success-2.log`, commit `a4d6a71` · before: pass, evidence `wiki/tasks/2026-12-24-importer-database-down/live/import-success-1.log`, commit `a4d6a71`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
