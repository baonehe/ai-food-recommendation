# Test report for server-quarter

> [!SUCCESS] Pass
> Created `2026-11-26` · Updated `2026-11-26` · Command `docker compose exec -T backend uv run pytest` · Tests run `67`

<!-- Status: Pass · Fail · Not applicable when no test command is recorded or
     the recorded command is None. Set it from the run, not from expectation,
     with `task-step.sh --set . <task> test <status>`. The gates read steps.yml. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. The
     handover step of /baozi-build copies it into the PR text. -->

## Result
<!-- Pass/fail counts. -->

67 passed, 0 failed. The 4 tests in `tests/test_server_quarter.py` are among them.

## Cases
<!-- One line per acceptance criterion in requirement.md, in its order, with
     the test that checks it and what this run showed:
     - [x] <criterion>: `<test name>` passed
     - [ ] <criterion>: `<test name>` failed
     - [ ] <criterion>: no test
     A drive under Live check counts as a test, named as `<feature> <case>`.
     The steps live in the feature's Driving it section, not here. -->

- [x] `{ serverQuarter }` returns 200 with no `errors`, and `data.serverQuarter` is an integer from 1 to 4: `test_server_quarter_is_an_integer_from_one_to_four` passed
- [x] The value equals `(month - 1) // 3 + 1` for the UTC date read just before or just after the request: `test_server_quarter_is_the_quarter_of_a_utc_date_read_around_the_request` passed
- [x] The field still answers when the database refuses connections: `test_server_quarter_returns_when_the_database_refuses_connections` passed
- [x] `{ serverQuarter { x } }` fails with one error whose `extensions.code` is `BAD_REQUEST`, and `data` is null: `test_server_quarter_with_a_sub_selection_reports_bad_request` passed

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
     it showed. Step 6 of the test step of /baozi-build says when and how
     to fill it. Empty otherwise. -->

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. Step 7 of the test step of /baozi-build says how to record a
     drive. Empty otherwise. -->
<!-- live:begin -->
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
