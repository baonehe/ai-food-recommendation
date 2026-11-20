# Progress on graphql-db-schema-version

> [!SUCCESS] Complete
> Created `2026-11-18` · Updated `2026-11-18` · Started at `e1e9455e4b80f9c5813c1533d220c8e87b4884d1`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. In `apps/backend/tests/test_app_info.py`, set `APP_INFO_QUERY = "{ appInfo { dbSchemaVersion } }"`, change the expected body in `test_app_info_returns_the_schema_version_stored_in_app_meta` to `{"data": {"appInfo": {"dbSchemaVersion": expected}}}`, and add `test_app_info_reports_bad_request_for_the_old_schema_version_field`.
- [x] 2. Run `docker compose exec backend uv run pytest tests/test_app_info.py` and see the tests that send `APP_INFO_QUERY` and the new test fail.
- [x] 3. In `apps/backend/app/graphql/schema.py`, change `AppInfo` to store `db_schema_version: str`, and the resolver to `AppInfo(db_schema_version=app_info.get_schema_version())`.
- [x] 4. Run the same file again. Every test passes.
- [x] 5. Run `docker compose exec backend uv run pytest`, `ruff check`, `ruff format --check`, and `mypy app`. Each exits 0.
- [x] 6. Run `git diff --name-only 25b296b`. It lists only the two scoped files, files in this task's folder, and `knowledge-base/tasks/README.md`.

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

- simplify made no edits. It skipped these fixes:
  - Fold `test_app_info_reports_bad_request_for_the_old_schema_version_field` into `test_an_invalid_query_reports_bad_request` with `parametrize`, or drop it. Skipped because `plan.md` requires this test.
  - The `[error["extensions"]["code"] ...]` assertion repeats in about 11 places, with no shared helper or `conftest.py`. Skipped because a helper means editing files outside the scope.
  - `apps/backend/tests/test_graphql_app_version.py` duplicates the `client` and `unreachable_database` fixtures and `UNREACHABLE_URL` from `test_app_info.py`. A `conftest.py` would hold them. Skipped because it is outside the scope.
  - `schemaVersion` is still used in `apps/frontend/src/app/page.tsx`, `apps/frontend/src/graphql/app-info.graphql`, `apps/frontend/src/gql/graphql.ts`, `apps/frontend/src/app/page.test.tsx`, and `knowledge-base/operations/setup.md`. Skipped because the plan puts them out of scope. A frontend task has to rename them together, and the page shows the fallback error until then.
  - `get_schema_version` and `SCHEMA_VERSION_KEY` keep their names, because they name the `app_meta` row `schema_version`. Skipped because `plan.md` puts renaming them out of scope.
- `base-ref.sh` printed `origin/HEAD` as the base, so simplify read `20812b8..HEAD` plus the uncommitted working tree, because this change is not committed yet.

## Blocked on
<!-- Questions waiting on the user or the client. -->
