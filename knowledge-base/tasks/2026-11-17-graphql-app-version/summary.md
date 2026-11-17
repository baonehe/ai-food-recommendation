# Summary of graphql-app-version

> [!NOTE] Draft
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk `high`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a field `appVersion: String!` that returns the `project.version` of `apps/backend/pyproject.toml`. `schema.py` reads it once at import with the existing `read_project_version`, the same call `app/main.py` makes for the OpenAPI version, so the two values come from one file at process start and the resolver does no file or database work. A new file `apps/backend/tests/test_graphql_app_version.py` holds four tests, one for each behavior in the first four acceptance criteria.

```text
app.graphql.schema (import)
└── APP_VERSION = read_project_version(PYPROJECT_PATH)
Query.app_version (resolver) -> APP_VERSION
```

Read closely: the `APP_VERSION` line and the `app_version` resolver in `schema.py`, and `test_app_version_with_a_sub_selection_reports_bad_request`, which also checks the message `must not have a selection`.

## Why

The project owner wants to read the backend version over GraphQL without calling `/openapi.json`. Until the field exists, a GraphQL client has no way to ask for it.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ appVersion }` returns HTTP 200 with no `errors`, and `data.appVersion` equals `project.version` in `apps/backend/pyproject.toml`. · Evidence: `test_app_version_is_the_project_version_in_pyproject` passed in `docker compose exec backend uv run pytest` (34 passed)
- [x] `data.appVersion` equals `info.version` in the response of `GET /openapi.json` from the same app. · Evidence: `test_app_version_equals_the_openapi_info_version` passed in the same run
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.appVersion` and no `errors`. · Evidence: `test_app_version_returns_when_the_database_refuses_connections` passed in the same run
- [x] The query `{ appVersion { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_app_version_with_a_sub_selection_reports_bad_request` passed in the same run
- [x] The seven existing test files in `apps/backend/tests/` (`test_app_info.py`, `test_app_title.py`, `test_app_version.py`, `test_health.py`, `test_server_date.py`, `test_server_time.py`, `test_server_weekday.py`) still pass. · Evidence: the same run lists all seven files with every test passing, 34 passed and 0 failed in total

## Tests

Run from the project root, one command at a time, on 2026-11-17:

- `docker compose exec backend uv run pytest`: 34 passed in 2.95 s, across eight files.
- `docker compose exec frontend npm test`: 14 passed in 1 file.
- `docker compose exec backend uv run ruff check`, `ruff format --check`, `mypy app`, `docker compose exec frontend npm run lint`, `npm run format:check`, and `npx tsc --noEmit` all exit 0 with no findings.

Not tested: a production process started from a different working directory, because `PYPROJECT_PATH` resolves from `version.py` itself. No build command exists to run, see Open items.

## Evidence

None recorded.

## Merge danger

The change adds one field to `Query` and one read of `pyproject.toml` when `app.graphql.schema` is imported. The one fact it is safe because of: a GraphQL response holds only the fields a query selects, so every existing query returns the same data. Rung 4. A throwaway probe outside the repo ran with `apps/backend/.venv` and built a `Query` subclass with `app_version` under `CodedErrors`. `{ health serverWeekday }` returned the same data on the old and new schema. `{ appVersion }` returned `0.1.0` with no errors. The import-time value and `app.openapi()["info"]["version"]` were both `0.1.0`.

- `apps/backend/app/main.py:7` is the only importer of `app.graphql.schema`, found by `grep -rn "graphql.schema" apps/backend/app apps/backend/tests`. It already reads `pyproject.toml` at import on line 12, so the new read adds no failure the app does not have today. Rung 2.
- `apps/backend/tests/test_app_version.py:17-27` reloads `app.main` with a patched `PYPROJECT_PATH`. The reload does not re-run `app.graphql.schema`, which stays in `sys.modules`, so `APP_VERSION` keeps the real version during that test. No test in that file selects `appVersion`. Rung 3.
- `apps/frontend/codegen.ts:4` introspects the live schema, and `apps/frontend/src/gql/graphql.ts:25-28` is already stale, listing only `appInfo`. The only document, `apps/frontend/src/graphql/app-info.graphql:1-5`, selects `appInfo`, so a later codegen run adds a type and changes no query. `apps/frontend/src/app/page.test.tsx:82-90` compares that document only. Rung 2.
- No `schema.graphql`, snapshot file, or whole-schema test exists in either app, so nothing pins the full schema shape. Rung 2, by search.

## Handover checklist

- [x] Acceptance criteria · Evidence: all five criteria ticked above, each with a passing test from the 34-test backend run
- [ ] Lint, type check, tests, build · Not verified: lint, type check, and tests pass (commands under Tests), but `knowledge-base/operations/commands.md` records no build command ("None yet"), so no build ran
- [x] Architecture, design system, API contract · Evidence: `review.md` status is Cleared and `sh .claude/scripts/review-gate.sh . 2026-11-17-graphql-app-version` exits 0 with no open 🔴 finding
- [x] Tests for new behavior · Evidence: `apps/backend/tests/test_graphql_app_version.py` holds four tests for the new field, all passing
- [x] Secrets · Evidence: `git diff e62caca~1 e62caca --name-only` lists only `schema.py` and `test_graphql_app_version.py`, and no `.env` file. The test file keeps the placeholder URL `postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing`, the same constant `test_server_weekday.py` uses, which points at a port nothing listens on
- [x] Documentation · Evidence: `grep -rl serverWeekday . --include "*.md"` outside `tasks/` finds no README or API page that lists GraphQL fields, and no ADR changes

## Decisions made without asking

None.

## Knowledge base updates

None. `sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer, and the diff adds no business rule, table, convention, command, environment variable, or term. `knowledge-base/` has no `api/` pages to update.

## Rollback

Two-way. Revert the commit. It removes the field and the test file, and no data, migration, or config changes with it.

## Deployment

None.

## Open items

- Test Result: no build command is recorded in `knowledge-base/operations/commands.md`, so the build row of the Handover checklist is Not verified
- Test Result: 🟢 `apps/backend/tests/test_graphql_app_version.py:47`, `test_app_version_equals_the_openapi_info_version` indexes `data["appVersion"]` without first asserting status 200 and no `errors`, so a broken field fails it with `TypeError` and not with the GraphQL error. Unticked in `review.md`
- Test Result: `apps/frontend/src/gql/graphql.ts` does not list `appVersion` until GraphQL Code Generator reruns, which the requirement leaves out of scope
