# Test report for database-check-metric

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

- Backend: 295 passed, 0 failed
- Frontend: 39 passed, 0 failed
- Repository tests, run apart with `python3 tests/test_ci_workflow.py`: 8 passed, 0 failed. The header count leaves them out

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

- [x] AC1: a new process returns `count` 0 and a UTC `since` between its launch and its first request · `test_a_new_process_has_counted_nothing_since_it_started` passed
- [x] AC2: three failed checks add 3, a successful one adds nothing, and `since` stays · `test_each_failed_check_adds_one_and_a_successful_one_adds_nothing` passed
- [x] AC3: a restart sets `count` to 0 and a later `since` · `test_a_restart_starts_again_from_zero` passed
- [x] AC4: reading the count gives no `errors`, opens no database connection, and leaves `count` unchanged · `test_reading_the_count_opens_no_database_connection` passed
- [x] AC5: a wrong token gives the same result as none · `test_a_wrong_token_gives_the_same_reply` passed
- [x] AC6: a misspelled field returns `BAD_REQUEST` · `test_a_misspelled_field_is_a_bad_request_that_names_the_type` passed
- [x] AC7: 20 failures at the same time add 20 · `test_twenty_failures_at_once_add_twenty` passed
- [x] AC8: one request can hold both fields, and three aliases add 3 · `test_one_request_can_hold_both_fields` and `test_three_aliases_add_three` passed
- [x] AC9: each failed check writes one warning line with the class alone · `test_returns_false_and_logs_the_class_when_the_database_fails` and the stderr check of `test_a_restart_starts_again_from_zero` passed
- [x] AC10: a check that waits its full 8 seconds adds 1 and logs `TimeoutError` · `test_a_check_that_waits_out_its_time_adds_one` passed
- [x] AC11: a cancelled check adds nothing and logs nothing · `test_a_cancelled_check_adds_nothing` passed
- [x] AC12: the design lists the field and its exception to the token rule · `test_the_design_lists_the_public_field` passed
- [x] AC13: the deploy page shows the query, the reset, and the log search · `test_the_deploy_page_shows_the_query_the_reset_and_the_search` passed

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

- Log `database.unreachable`: seen, `test_a_restart_starts_again_from_zero` reads two lines from the stderr of a Uvicorn process
- Metric `databaseCheckFailures.count`: seen, `test_a_restart_starts_again_from_zero` reads 2 from the same process through GraphQL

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
- `databaseCheckFailures` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-database-check-metric/live/databaseCheckFailures-failure-2.log`, commit `db21666`
- `failed-checks` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-database-check-metric/live/failed-checks-success-1.log`, commit `db21666`
- `failed-checks` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-database-check-metric/live/failed-checks-failure-1.log`, commit `db21666`
- `codegen` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-database-check-metric/live/codegen-success-1.log`, commit `db21666`
- `databaseCheckFailures` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-database-check-metric/live/databaseCheckFailures-success-1.log`, commit `db21666`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
