# Test report for graphql-request-cost

> [!SUCCESS] Pass
> Created `2026-12-23` · Updated `2026-12-23` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `323` · Scope `full`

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

323 passed, 0 failed: 284 in the backend with Pytest, 39 in the frontend with Vitest, run again after the last fix round. The 6 tests of `tests/test_ci_workflow.py` run apart from that command. They passed before the review and were not run again, because the permission prompt refused the command. No file they read changed since.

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

- [x] AC1: Each hostile request is refused within 1 second, and `health` answers within 1 second · `request-cost failure` passed, 15 of 15 expectations, the slowest refusal in 0.010 s
- [x] AC2: Requests at the limits finish within 1 second, and the reported one does over POST, GET, and WebSocket · `apps/backend/tests/test_graphql_request_cost.py::test_a_request_at_the_limits_finishes_within_a_second` passed, 22 cases. `test_conflicting_fields_in_nested_inline_fragments_are_refused_within_a_second` passed, 3 cases, and `test_long_texts_in_repeated_fields_finish_within_a_second` passed
- [x] AC3: `live/measure.py` finds no request that takes 0.25 seconds · `request-measure success` passed, 594 designed and 11,688 random shapes, the slowest in 0.069 s
- [x] AC4: A query over 1,000 tokens or 100 parts is refused, and 100 plain fields are answered · `apps/backend/tests/test_graphql_request_cost.py::test_a_request_over_a_limit_is_refused` passed, 10 cases. `test_graphql_dish.py::test_a_request_with_100_fields_is_answered` and `test_a_request_with_more_than_100_fields_is_refused` passed
- [x] AC5: A POST body over 65,536 bytes gets 413, and a WebSocket message over that size closes the connection · `apps/backend/tests/test_graphql_request_cost.py::test_a_body_over_64_kb_is_refused` passed, 2 cases. `websocket-limit failure` passed, 9 of 9 expectations, and `websocket-limit success` passed
- [x] AC6: `AppInfo`, `DatabaseStatus`, and `dish(id)` answer as before · `request-cost success` passed, 5 of 5 expectations, with `dish` driven only to `NOT_FOUND`. `test_graphql_dish.py`, `test_app_info.py`, and `test_database_reachable.py` passed
- [x] AC7: The standard schema query answers when introspection is on, and type generation leaves no change · `apps/backend/tests/test_introspection.py::test_the_standard_introspection_query_answers_when_turned_on` passed. `npm run codegen` ran and left no change in `apps/frontend/src/gql`
- [x] AC8: The log of an error is short, and an unexpected failure keeps its traceback · `apps/backend/tests/test_graphql_request_cost.py::test_the_error_log_is_short_and_keeps_tracebacks` passed
- [x] AC9: An error holds no `locations` · `apps/backend/tests/test_graphql_request_cost.py::test_an_error_holds_no_locations` passed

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

Failed 23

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
- `request-cost` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/request-cost-failure-3.log`, commit `52b351f` · before: fail, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/request-cost-failure-2.log`, commit `52b351f`
- `request-cost` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/request-cost-success-2.log`, commit `52b351f` · before: pass, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/request-cost-success-1.log`, commit `52b351f`
- `websocket-limit` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/websocket-limit-success-1.log`, commit `52b351f`
- `websocket-limit` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/websocket-limit-failure-1.log`, commit `52b351f`
- `codegen` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/codegen-success-2.log`, commit `52b351f`
- `request-measure` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-graphql-request-cost/live/request-measure-success-2.log`, commit `52b351f`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
