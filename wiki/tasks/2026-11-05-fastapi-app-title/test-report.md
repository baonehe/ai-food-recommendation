# Test report for 2026-11-05-fastapi-app-title

> [!SUCCESS] Pass
> Created `2026-11-05` · Updated `2026-11-05` · Command `docker compose exec backend uv run pytest` · Tests run `10`

## Result

10 passed, 0 failed in 2.78s. The suite is `tests/test_app_info.py` (9 tests) and `tests/test_app_title.py` (1 test).

## Failures

None.

## Baseline

## Replaced tests

## Base run

Failed 1

The task's new test, `tests/test_app_title.py::test_openapi_document_carries_the_app_title`, ran on base commit `17c8717` in a temporary worktree with the same `uv run pytest` through a one-off backend container. It failed with `assert 'FastAPI' == 'AI Food Recommendation API'`. On the branch it passes.

## Measurement

## Visual diff

## Browser check

Reached: code only. No browser check ran. `skill-select.sh` listed `accessibility` because the working tree holds uncommitted frontend files of task `2026-11-03-frontend-typed-query`, and `diff-scope.sh` reports them. This task's committed scope is `apps/backend/app/main.py` and `apps/backend/tests/test_app_title.py`. Neither renders a page.

## Live check

<!-- live:begin -->
<!-- live:end -->
