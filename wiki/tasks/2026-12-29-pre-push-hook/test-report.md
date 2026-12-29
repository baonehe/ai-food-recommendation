# Test report for pre-push-hook

> [!SUCCESS] Pass
> Created `2026-12-29` · Updated `2026-12-29` · Command `python3 tests/test_ci_workflow.py && docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `410` · Scope `full`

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

410 passed, 0 failed: 26 in `tests/test_ci_workflow.py`, 304 in the backend, 80 in the frontend.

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

- [x] AC1: the push runs the `check:` line once and goes through · `PrePushHookTest.test_a_push_goes_through_when_the_checks_pass` passed
- [x] AC2: a failed check stops the push · `PrePushHookTest.test_a_failing_check_stops_the_push` passed
- [x] AC3: containers not running or Compose failing stops the push · `test_containers_that_do_not_run_stop_the_push_before_any_check`, `test_a_compose_error_is_shown`, and `test_compose_warnings_do_not_stop_the_checks` passed
- [x] AC4: files on disk that differ give one warning · `test_files_that_differ_from_the_pushed_commit_give_one_warning` and `test_files_that_match_the_pushed_commit_give_no_warning` passed
- [x] AC5: a push that updates no branch runs no check · `test_a_push_that_updates_no_branch_runs_no_check` and `test_a_branch_pushed_with_a_tag_or_a_deletion_runs_the_checks` passed
- [x] AC6: one `git config` command turns the hook on · `test_the_command_of_the_setup_page_turns_the_hook_on` and `test_git_tracks_the_hook_as_executable` passed. The second checks the file on disk, and the tracked mode only once Git tracks the hook, by the user's answer
- [x] AC7: a changed line runs at the next push, a missing one stops it · `test_the_hook_runs_the_line_the_page_holds_now` and `test_a_page_without_a_check_line_stops_the_push` passed
- [x] AC8: the setup page explains the hook · `DocsTest.test_the_setup_page_explains_the_pre_push_hook` passed
- [x] AC9: AC1 to AC5 and AC7 have tests that CI runs · `PrePushHookTest` passed, and the "Recorded commands" step of `ci.yml` runs the file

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
- `pre-push-hook` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-29-pre-push-hook/live/pre-push-hook-success-1.log`, commit `72d744c`
- `pre-push-hook` failure: pass, exit 1 against 1, evidence `wiki/tasks/2026-12-29-pre-push-hook/live/pre-push-hook-failure-1.log`, commit `72d744c`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
