# Test report for 2026-11-03-backend-app-info

> [!SUCCESS] Pass
> Created `2026-11-03` · Updated `2026-11-03` · Command `docker compose exec backend uv run pytest` · Tests run `9`

<!-- Status: `[!SUCCESS] Pass` · `[!DANGER] Fail` · `[!QUOTE] Not applicable`
     when no test command is recorded or the recorded command is None. Set it
     from the run, not from expectation. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. /b-ship
     copies it into the PR text. -->

## Result

9 passed, 0 failed, in 2.95 s, run again before publishing, after a `touch` of `app/main.py` changed its modification time. The run used the running `backend` container and the Compose Postgres. Four tests were added after review round 1: a missing `schema_version` row, a missing table, an invalid query, and a lock that blocks the query.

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
<!-- Only when the change touches UI paths, the ones that make skill-select.sh
     select accessibility: what browser-testing-with-devtools checked in a
     real browser, page by page, and what it found. Empty otherwise.
     Start with the mode actually reached, not the one asked for:
     Reached: browser · screenshot · code only. A check that fell back to
     reading code says why, so it never reads as a browser pass. -->

## Live check
<!-- Only when plan.md lists Features to verify. live-check.sh render writes
     this section from live-check.tsv, one line per feature and case, between
     the two markers below, so a drive is recorded with live-check.sh run or
     live-check.sh record and never typed here. test-gate.sh refuses a listed
     feature with no passing success row and no passing failure row. Empty
     otherwise. -->
<!-- live:begin -->
<!-- live:end -->
