# Plan for fastapi-app-title

> [!SUCCESS] Approved
> Created `2026-11-05` · Updated `2026-11-05` · Kind `fix` · Requirement `1460331253 1264`

## Options considered

### Option A: set `title` in the `FastAPI()` call

Pass `title="AI Food Recommendation API"` to the constructor in `apps/backend/app/main.py`. One line changes and nothing else moves.

### Option B: set `app.title` after construction

Assign the attribute after `FastAPI()`. FastAPI builds its docs routes from the constructor arguments, so the assignment can leave them with the old title.

### Recommendation

Option A, because the constructor is where FastAPI reads the title for the OpenAPI document and the docs pages.

## Breakdown

1. Add a test that reads `info.title` from `GET /openapi.json` and expects `AI Food Recommendation API`, and watch it fail.
2. Pass `title="AI Food Recommendation API"` to `FastAPI()` in `apps/backend/app/main.py`, and watch the test pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/main.py
- apps/backend/tests/test_app_title.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/tests/test_app_info.py:17-19`: the `client` fixture that wraps `app` in a `TestClient`.
- `apps/backend/tests/test_app_info.py:126-134`: a test that asserts on one response value.

## Blast radius

None: `app.title` is read only by FastAPI when it builds the OpenAPI document and the docs pages. A search of `apps/` for `app.title` and `openapi` finds no other reader. The `/graphql` route and the CORS middleware do not use it.

## Answered up front

- Unused code: keep
- Tests: `docker compose exec backend uv run pytest`
- Base: `17c8717`, the head of `chore/upgrade-baoos` when the task started. The work stays on that branch, which the user confirmed.
- Questions the build may raise: None: the change is one constructor argument and one new test file.

## Test seams

- `GET /openapi.json` through `TestClient`. It catches a wrong or missing title in the generated document. It misses the rendered docs page.

## Risks

The branch holds uncommitted frontend files of another task. This plan touches none of them.

## Rollback

Revert the commit. The title goes back to the FastAPI default.
