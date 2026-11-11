# Test report for github-actions-ci

> [!SUCCESS] Pass
> Created `2026-11-11` · Updated `2026-11-11` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `32`

## Result

The full suite ran on the GitHub-hosted runner in run 42985803248. Pytest printed `18 passed in 2.95s`. Vitest printed `14 passed`. The same run's lint step printed `All checks passed!`, `Success: no issues found in 6 source files`, and `All matched files use Prettier code style!`. The build step printed `Compiled successfully in 4.3s` and listed the `/` route. The codegen step exited 0.

`python3 tests/test_ci_workflow.py` printed `OK` for 4 tests before that run, on this machine.

## Failures

None on run 42985803248. Run 42985409077 failed the codegen step because `Query` in `apps/frontend/src/gql/graphql.ts` had no `health` field. The following commit added that field, and run 42985803248 passed.

## Baseline

## Replaced tests

## Base run

## Measurement

## Visual diff

## Live check

## Browser check
