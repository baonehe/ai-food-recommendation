# Test report for 2026-11-05-openapi-version-from-package

> [!SUCCESS] Pass
> Created `2026-11-05` · Updated `2026-11-05` · Command `docker compose --project-directory /home/baotdg/source/workspace/ai-food-recommendation run --rm --no-deps -v /home/baotdg/orca/workspaces/ai-food-recommendation/feat-openapi-version-from-package/apps/backend:/app backend uv run pytest` · Tests run `18`

<!-- Status: `[!SUCCESS] Pass` · `[!DANGER] Fail` · `[!QUOTE] Not applicable`
     when no test command is recorded or the recorded command is None. Set it
     from the run, not from expectation. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. /b-ship
     copies it into the PR text. -->

## Result

18 passed, 0 failed, in 2.84s. The run collected `test_app_info.py` (9), `test_app_title.py` (1), `test_app_version.py` (5), and `test_health.py` (3).

The command comes from **Answered up front** in `plan.md` version 2. It mounts this worktree's `apps/backend` on `/app`, because the running backend container mounts the main checkout. `operations/commands.md` still lists `docker compose exec backend uv run pytest` and says no test exists yet.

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
