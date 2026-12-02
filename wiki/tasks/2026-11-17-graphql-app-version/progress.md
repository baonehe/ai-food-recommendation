# Progress on graphql-app-version

> [!SUCCESS] Complete
> Created `2026-11-17` · Updated `2026-11-17` · Started at `380ee63432aa7fb7d5db8c8d1af4fa4bc48082b8`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Create `apps/backend/tests/test_graphql_app_version.py` with the four tests, mirroring `test_server_weekday.py`
- [x] 2. Run `docker compose exec backend uv run pytest tests/test_graphql_app_version.py`; all four fail
- [x] 3. In `apps/backend/app/graphql/schema.py`, add `APP_VERSION` and the `app_version` field
- [x] 4. Run the same file again; all four pass
- [x] 5. Run the backend suite, `docker compose exec backend uv run pytest`; all eight test files pass
- [x] 6. Commit with `feat: add appVersion GraphQL field returning the backend project version`

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /baozi-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify fixed nothing. Skipped candidates:
  - `schema.py` and `app/main.py` each read the project version at import. Sharing one value needs an edit to `main.py` or `app/version.py`, outside the scope. Cost: one small file read at startup.
  - The test reads `pyproject.toml` with `tomllib` itself and does not call `read_project_version`, so it does not check the implementation against itself.
  - `client`, `unreachable_database`, and `UNREACHABLE_URL` repeat across 6 test files with no `conftest.py`. Moving them edits other test files, outside the scope.
  - `test_app_version_equals_the_openapi_info_version` overlaps `test_app_version.py` in part. Kept, because it is the only test that ties the GraphQL field to the OpenAPI version.

## Blocked on
<!-- Questions waiting on the user or the client. -->
