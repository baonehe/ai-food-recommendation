# Summary of 2026-11-05-fastapi-app-title

> [!NOTE] Draft
> Created `2026-11-05` · Updated `2026-11-05`

## What changed

`apps/backend/app/main.py` now builds the app with `FastAPI(title="AI Food Recommendation API")`. FastAPI reads the title from the constructor when it builds the OpenAPI document and the docs pages, so one argument is enough. A new test, `apps/backend/tests/test_app_title.py`, reads `info.title` from `GET /openapi.json` through `TestClient`.

```diff
-app = FastAPI()
+app = FastAPI(title="AI Food Recommendation API")
```

Read closely: the single changed line in `apps/backend/app/main.py`, and that the test file defines its own `client` fixture, copied from `tests/test_app_info.py`.

## Why

The backend showed FastAPI's default title in its OpenAPI document and docs pages, so anyone opening them could not tell which service they were looking at. The title is now the project's API name.

## Acceptance criteria

- [x] `app.title` in `app.main` equals `AI Food Recommendation API`. · Evidence: `docker compose exec -T backend uv run python -c "from app.main import app; print(app.title)"` printed `AI Food Recommendation API`
- [x] `GET /openapi.json` returns a document whose `info.title` is `AI Food Recommendation API`. · Evidence: `tests/test_app_title.py::test_openapi_document_carries_the_app_title` passed in the full run
- [x] The `/graphql` route and the CORS settings behave as before, and the tests in `apps/backend/tests/test_app_info.py` still pass. · Evidence: `git diff 17c8717 -- apps/backend/app/main.py` changes only the `FastAPI()` line, and `tests/test_app_info.py` passed 9 of 9 in the full run

## Tests

Command: `docker compose exec -T backend uv run pytest` (the recorded command without the TTY, because the shell has none). Result: 10 passed in 2.78s, which is `tests/test_app_info.py` (9 tests) and `tests/test_app_title.py` (1 test).

Not tested: the rendered `/docs` page, because the test reads the OpenAPI document and `test-report.md` ran no browser check. Lint, type check, and build were not run, because `operations/commands.md` records no command for them.

## Evidence

Base run: failed 1. The new test ran on base commit `17c8717` in a temporary worktree with the same `uv run pytest` through a one-off backend container. It failed with `assert 'FastAPI' == 'AI Food Recommendation API'`. On the branch it passes. This comes from `test-report.md`, written by `/b-test`; this run did not repeat it.

## Merge danger

None: `app.title` is read only by FastAPI when it builds the OpenAPI document and the docs pages. A search of `apps/` for `app.title` and `openapi` finds no other reader. The `/graphql` route and the CORS middleware do not use it.

## Handover checklist

- [x] Acceptance criteria · Evidence: all three criteria above carry evidence
- [ ] Lint, type check, tests, build · Not verified: tests pass (10 of 10), but `operations/commands.md` records no lint, type check, or build command, so there is no output to show
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared with no open 🔴 finding, and `review-gate.sh` exited 0
- [x] Tests for new behavior · Evidence: the new title behavior has `test_openapi_document_carries_the_app_title`
- [x] Secrets · Evidence: the task's two files hold one string literal and no `.env` file or key
- [x] Documentation · Evidence: the change adds no endpoint, variable, or command, and touches no README, API doc, or ADR

## Decisions made without asking

- The fix playbook says to commit the failing test before the fix. No commit was made, because committing needs the user's request. The test was run and failed with `'FastAPI' == 'AI Food Recommendation API'` before the change to `main.py`. To record it now, commit `apps/backend/tests/test_app_title.py` and `apps/backend/app/main.py` as two commits.

## Knowledge base updates

Deferred to `/b-knowledge`. No page was edited.

1. `knowledge-base/TESTING.md`, section "What is tested, and at what level". It says "No test exists yet", and the backend now has 10 tests in `apps/backend/tests/`. Proposed patch: replace the first sentence with "Backend API tests exist in `apps/backend/tests/` and run with Pytest. The levels below are the plan in Step 6 of `AI-Food-Recommendation-Engineering-Playbook.md`." Status: deferred.
2. `knowledge-base/operations/commands.md`, section "The command for the full suite, and for a single file or test". It says "None yet. No test exists." above a recorded full-suite command. Proposed patch: delete that sentence and keep the two command lines. Status: deferred.

Both gaps predate this task, and the new test file adds to them.

## Rollback

Two-way. Revert the commit. The title goes back to the FastAPI default.

## Deployment

None.

## Open items

- Danger: the working tree holds uncommitted frontend files of task `2026-11-03-frontend-typed-query`, and a commit that stages everything would ship them with this fix. Stage only `apps/backend/app/main.py` and `apps/backend/tests/test_app_title.py`.
- Test Result: the rendered `/docs` page was not checked.
- Test Result: lint, type check, and build were not verified, because no command for them is recorded.
- Test Result: the 🟢 design suggestion in `review.md` is open. The `client` fixture in `apps/backend/tests/test_app_title.py:9` repeats the one in `apps/backend/tests/test_app_info.py:17-19`, and a shared `conftest.py` is outside this task's scope.
