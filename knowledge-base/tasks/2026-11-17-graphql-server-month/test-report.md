# Test report for graphql-server-month

> [!SUCCESS] Pass
> Created `2026-11-17` · Updated `2026-11-17` · Command `docker compose exec backend uv run pytest` · Tests run `34`

<!-- Status: Pass · Fail · Not applicable when no test command is recorded or
     the recorded command is None. Set it from the run, not from expectation,
     with `task-step.sh --set . <task> test <status>`. The gates read steps.yml. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. /baozi-handover
     copies it into the PR text. -->

## Result

34 passed, 0 failed in 2.87s. The 4 new tests in `tests/test_server_month.py` and the 30 existing ones all pass.

## Cases

- [x] `{ serverMonth }` returns HTTP 200 with no `errors` and one of the twelve names: `test_server_month_is_one_of_the_twelve_english_names` passed
- [x] `data.serverMonth` is the month name of the UTC date read before or after the request: `test_server_month_is_the_name_of_a_utc_month_read_around_the_request` passed
- [x] The query still returns `data.serverMonth` with no `errors` when the database refuses connections: `test_server_month_returns_when_the_database_refuses_connections` passed
- [x] `{ serverMonth { x } }` returns `data` null and `BAD_REQUEST`: `test_server_month_with_a_sub_selection_reports_bad_request` passed
- [x] The seven existing test files still pass: the 30 existing tests in `test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`, and `test_server_weekday.py` passed

## Failures

None.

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
