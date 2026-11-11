# Test report for 2026-11-03-operations-commands

> [!SUCCESS] Pass
> Created `2026-11-11` · Updated `2026-11-11` · Command `docker compose exec backend uv run pytest && docker compose exec frontend npm test` · Tests run `32`

<!-- Status: `[!SUCCESS] Pass` · `[!DANGER] Fail` · `[!QUOTE] Not applicable`
     when no test command is recorded or the recorded command is None. Set it
     from the run, not from expectation. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. /b-ship
     copies it into the PR text. -->

## Result

32 passed, 0 failed. `docker compose exec backend uv run pytest` reported `18 passed in 2.69s` (`test_app_info.py` 9, `test_app_title.py` 1, `test_app_version.py` 5, `test_health.py` 3). `docker compose exec frontend npm test` reported `14 passed` in `src/app/page.test.tsx`. Both commands are the full-suite line in `knowledge-base/operations/commands.md`, and both are named under **Answered up front** in `plan.md`.

## Failures

None.

## Baseline

## Replaced tests

## Base run

## Measurement

## Visual diff

## Browser check

## Live check
<!-- live:begin -->
<!-- live:end -->
