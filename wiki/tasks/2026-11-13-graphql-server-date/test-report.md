# Test report for graphql-server-date

> [!SUCCESS] Pass
> Created `2026-11-13` · Updated `2026-11-13` · Command `docker compose exec backend uv run pytest` · Tests run `22`

<!-- Status: Pass · Fail · Not applicable when no test command is recorded or
     the recorded command is None. Set it from the run, not from expectation,
     with `task-step.sh --set . <task> test <status>`. The gates read steps.yml. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. /baozi-ship
     copies it into the PR text. -->

## Result

22 passed, 0 failed, in 2.96s. The run collected 22 tests: 18 from the four existing files and 4 from `tests/test_server_date.py`.

## Cases

- [x] `{ serverDate }` returns HTTP 200 and a string that matches `^\d{4}-\d{2}-\d{2}$` and parses with `date.fromisoformat`: `test_server_date_is_an_iso_date_string` passed
- [x] The parsed date lies between two readings of `datetime.now(UTC).date()` taken around the request: `test_server_date_lies_between_two_readings_of_the_utc_date` passed
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the query still returns `data.serverDate` and no `errors`: `test_server_date_returns_when_the_database_refuses_connections` passed
- [x] `{ serverDate { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`: `test_server_date_with_a_sub_selection_reports_bad_request` passed
- [x] The existing tests in `test_app_info.py`, `test_health.py`, `test_app_title.py`, and `test_app_version.py` still pass: all 18 passed in this run (9, 3, 1, and 5)

Every criterion has a test. The plan lists no features to verify, and `skill-select.sh` did not list `accessibility`, so there is no Live check or Browser check.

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
