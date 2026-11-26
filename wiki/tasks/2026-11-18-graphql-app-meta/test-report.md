# Test report for graphql-app-meta

> [!SUCCESS] Pass
> Created `2026-11-18` · Updated `2026-11-18` · Command `docker compose exec backend uv run pytest` · Tests run `54`

<!-- Status: Pass · Fail · Not applicable when no test command is recorded or
     the recorded command is None. Set it from the run, not from expectation,
     with `task-step.sh --set . <task> test <status>`. The gates read steps.yml. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. /baozi-handover
     copies it into the PR text. -->

## Result
<!-- Pass/fail counts. -->

54 passed, 0 failed. `tests/test_app_meta.py` ran 19 of them. `ruff check`, `ruff format --check`, and `mypy app` exit 0.

## Cases
<!-- One line per acceptance criterion in requirement.md, in its order, with
     the test that checks it and what this run showed:
     - [x] <criterion>: `<test name>` passed
     - [ ] <criterion>: `<test name>` failed
     - [ ] <criterion>: no test
     A drive under Live check counts as a test, named as `<feature> <case>`.
     The steps live in the feature's Driving it section, not here. -->

- [x] `{ appMeta(key: "schema_version") }` returns HTTP 200, no `errors`, and the stored value: `test_app_meta_returns_the_value_of_the_schema_version_row` passed
- [x] `{ appMeta(key: "no_such_key") }` returns no `errors` and `null`: `test_app_meta_returns_null_for_a_missing_key` passed
- [x] A 64-character key passes the check and returns `null`: `test_app_meta_accepts_a_64_character_key` passed
- [x] Each of the seven invalid keys returns `null` and `["BAD_REQUEST"]`: `test_app_meta_rejects_an_invalid_key` passed for all 7 keys
- [x] No `BAD_REQUEST` response contains the key it was sent: `test_app_meta_rejects_an_invalid_key` passed, which walks every string in the decoded body
- [x] An invalid key still returns `BAD_REQUEST` with an unreachable database: `test_app_meta_rejects_an_invalid_key_before_reading_the_database` passed for all 7 keys
- [x] A valid key with an unreachable database returns `["DATABASE_UNAVAILABLE"]` and no password or host: `test_app_meta_reports_database_unavailable_without_exception_text` passed. `test_app_meta_reports_database_unavailable_when_a_lock_blocks_the_query` passed for the lock case
- [x] The whole backend suite passes, and `ruff check`, `ruff format --check`, and `mypy app` exit 0: `docker compose exec backend uv run pytest` passed 54, and the three checks exited 0 in this run
- [x] `git diff --name-only 843fde4` lists only backend paths, this task's folder, and `knowledge-base/tasks/README.md`: checked in this run, it lists `schema.py`, `test_app_meta.py`, five files in this task's folder, and the README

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

## Browser check
<!-- First line `Reached: browser`, `Reached: screenshot`, or
     `Reached: code only`, then one line per page: what was checked and what
     it showed. /baozi-test step 7 says when and how to fill it. Empty
     otherwise. -->

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. /baozi-test step 8 says how to record a drive. Empty otherwise. -->
<!-- live:begin -->
<!-- live:end -->
