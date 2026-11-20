# Test report for graphql-db-schema-version

> [!SUCCESS] Pass
> Created `2026-11-18` · Updated `2026-11-18` · Command `docker compose exec backend uv run pytest` · Tests run `35`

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

35 passed, 0 failed in 2.93s. `docker compose exec backend uv run ruff check`, `ruff format --check`, and `mypy app` each exited 0. The plan lists no feature to verify and `risk-areas.sh` lists `api` and `security` only, so there is no Live check and no Browser check.

## Cases
<!-- One line per acceptance criterion in requirement.md, in its order, with
     the test that checks it and what this run showed:
     - [x] <criterion>: `<test name>` passed
     - [ ] <criterion>: `<test name>` failed
     - [ ] <criterion>: no test
     A drive under Live check counts as a test, named as `<feature> <case>`.
     The steps live in the feature's Driving it section, not here. -->

- [x] `{ appInfo { dbSchemaVersion } }` returns 200 with no `errors` and the `app_meta` value: `test_app_info_returns_the_schema_version_stored_in_app_meta` passed
- [x] `{ appInfo { schemaVersion } }` returns `data` null and code `BAD_REQUEST`: `test_app_info_reports_bad_request_for_the_old_schema_version_field` passed
- [x] An unreachable database returns `DATABASE_UNAVAILABLE` with no password or host: `test_app_info_reports_database_unavailable_without_exception_text` passed
- [x] `test_app_info.py` queries `dbSchemaVersion` and the backend suite passes: the full backend run, 35 passed. Only the `BAD_REQUEST` test still sends `schemaVersion`, on purpose.
- [x] `git diff --name-only 25b296b` lists only `apps/backend/` paths and this task's folder: the command listed `schema.py`, `test_app_info.py`, the task folder, and `knowledge-base/tasks/README.md`, which the plan counts with the task folder because the `task-dashboard` hook rewrites it. This is a command run, not a test.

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
