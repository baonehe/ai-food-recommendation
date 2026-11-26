# Summary of graphql-server-date

> [!NOTE] Draft
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk `low`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a resolver `server_date`, placed after `health`. Strawberry exposes it as `serverDate: String!`, and it returns `datetime.now(UTC).date().isoformat()`, such as `2026-11-13`. The resolver reads only the clock, so it answers while Postgres is down. A plain `String!` keeps the field as simple as `health` and leaves the frontend codegen output unchanged.

```text
POST /graphql { serverDate }
  Query.server_date -> datetime.now(UTC).date().isoformat()
```

Read closely: `apps/backend/tests/test_server_date.py`, which holds four tests (format, range, unreachable database, sub-selection) and repeats the `client` and `unreachable_database` fixtures of `test_health.py`.

## Why

The backend has no field that reports the server's current date. A client that needs the date in UTC has to compute it itself, with its own clock and zone. This task adds that one field and tests it.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ serverDate }` returns HTTP 200 and `data.serverDate` is a string that matches `^\d{4}-\d{2}-\d{2}$` and that `date.fromisoformat` parses. · Evidence: `test_server_date_is_an_iso_date_string` in `apps/backend/tests/test_server_date.py`, passed in `docker compose exec backend uv run pytest` (22 passed)
- [x] The parsed date lies between two readings of `datetime.now(UTC).date()` taken before and after the request. · Evidence: `test_server_date_lies_between_two_readings_of_the_utc_date`, passed in the same run
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverDate` and no `errors`. · Evidence: `test_server_date_returns_when_the_database_refuses_connections`, passed in the same run
- [x] The query `{ serverDate { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_server_date_with_a_sub_selection_reports_bad_request`, passed in the same run
- [x] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`) still pass. · Evidence: the same run collected 22 tests, 18 from these four files (9, 1, 3, and 5 for `test_app_info.py`, `test_app_title.py`, `test_health.py`, and `test_app_version.py`) and all passed

## Tests

- `docker compose exec backend uv run pytest`: 22 passed in 4.73s.
- `docker compose exec frontend npm test`: 14 passed in 3.50s, 1 file.
- Before the field existed, `docker compose exec backend uv run pytest tests/test_server_date.py` gave 3 failed and 1 passed. The sub-selection test passed on the base because the base already answers an unknown field with `BAD_REQUEST`.

Not tested: the deployed service, the server clock itself, and the frontend client. On a host whose zone is not UTC the range test catches a local-zone date. On a UTC host it cannot. If the host clock steps backward across a date boundary during the call, the range test fails. No build command exists, so no build ran.

## Evidence

None recorded.

## Merge danger

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverDate` gets the same response as before. The new import of `datetime` in `schema.py` shadows no existing name there.

A probe on 2026-11-13 in the backend container built a `Query` with only this resolver and ran it in memory, writing nothing in the repo. `{ serverDate }` returned `2026-11-13`, so Strawberry exposes `server_date` as `serverDate`. The probe did not load `CodedErrors`, so the `BAD_REQUEST` code stays covered by the existing `health` test of the same shape and by the sub-selection test here.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, and `serverDate`:

- `apps/backend/app/main.py` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- The four existing backend test files post only their own queries. Breakdown item 3 reruns all 18.
- `apps/frontend` sends `appInfo` only. Its next codegen run adds `serverDate` to the generated `Query` type, and no frontend code reads it.

## Handover checklist

- [x] Acceptance criteria · Evidence: all five criteria ticked above, each with a passing test
- [ ] Lint, type check, tests, build · Not verified: build, because `knowledge-base/operations/commands.md` records `command: none` for the production build. Lint, type check, and tests passed in this run: `ruff check` (All checks passed), `ruff format --check` (13 files already formatted), `mypy app` (no issues in 6 source files), `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` (all exit 0), `pytest` (22 passed), and `npm test` (14 passed)
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared with no open 🔴 finding, and `review-gate.sh` exited 0
- [x] Tests for new behavior · Evidence: the new `serverDate` field has four tests in `apps/backend/tests/test_server_date.py`
- [x] Secrets · Evidence: `git diff --name-only 66ef202 HEAD` lists no `.env` file, and the test file holds only the placeholder URL `postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing`, copied from `test_health.py`
- [x] Documentation · Evidence: `knowledge-base/` has no `api/` pages, and no page lists the schema's fields, so none needs an update

## Decisions made without asking

- On the base, `docker compose exec backend uv run pytest tests/test_server_date.py` gave `3 failed, 1 passed`. The format, range, and unreachable database tests failed with `Cannot query field 'serverDate' on type 'Query'`. The sub-selection test passed on its first run, as the plan expected, and it stays as the requirement states it.

## Knowledge base updates

none. The diff changes no business rule, table, convention, environment variable, or command, and `kb-pointer-check.sh` printed no broken pointer. No `GLOSSARY.md` term applies.

## Rollback

Two-way. Revert the commit. `serverDate` leaves the schema and nothing else depends on it.

## Deployment

None.

## Open items

- Test Result: 🟡 (design) `apps/backend/tests/test_server_date.py:16` repeats the `client` and `unreachable_database` fixtures and `UNREACHABLE_URL` of `test_health.py`, and the same pair sits in `test_app_info.py`, `test_app_title.py`, and `test_app_version.py`. A shared `tests/conftest.py` is a follow-up task, because `conftest.py` is outside this plan's scope
- Test Result: the production build is not verified, because the project has no build command yet
