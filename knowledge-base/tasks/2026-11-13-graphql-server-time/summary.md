# Summary of graphql-server-time

> [!NOTE] Draft
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk `low`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a `serverTime: String!` field. The resolver `server_time` returns `datetime.now(UTC).isoformat()`, for example `2026-11-13T10:15:30.123456+00:00`. It reads the clock only, so it calls no service and no database. A plain `String!` keeps the field like `health` and leaves the frontend codegen output unchanged, where Strawberry's `DateTime` scalar would map to `any`.

```text
Query
├── health: String!
└── serverTime: String!      new, datetime.now(UTC).isoformat()
```

Read closely: the four tests in the new `apps/backend/tests/test_server_time.py`, especially the range test `before <= parsed <= after`.

## Why

The backend had no way for a client to read the server's current time. This adds one read-only GraphQL field for it. Without it, a client has no API source for server time.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ serverTime }` returns HTTP 200 and `data.serverTime` is a string that `datetime.fromisoformat` parses. · Evidence: `test_server_time_returns_an_iso_8601_string` passed
- [x] The parsed value has a timezone with a zero UTC offset, and it lies between two readings of `datetime.now(UTC)` taken before and after the request. · Evidence: `test_server_time_is_utc_and_read_during_the_request` passed
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverTime` and no `errors`. · Evidence: `test_server_time_is_returned_when_the_database_refuses_connections` passed
- [x] The query `{ serverTime { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_server_time_with_a_sub_selection_reports_bad_request` passed
- [x] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`) still pass. · Evidence: `docker compose exec backend uv run pytest` printed `22 passed`, 18 of them from these four files

## Tests

Ran from the project root on 2026-11-13:

- `docker compose exec backend uv run pytest`: 22 passed in 3.00s.
- `docker compose exec frontend npm test`: 14 passed in 1 file.
- `docker compose exec backend uv run ruff check`: all checks passed. `ruff format --check`: 13 files already formatted. `mypy app`: no issues in 6 source files.
- `docker compose exec frontend npm run lint`, `npm run format:check`, and `npx tsc --noEmit`: all exit 0.

Not tested: the deployed service, the server clock itself, and the frontend client, because the task changes no frontend code and the field is not used there yet. No production build ran, because `knowledge-base/operations/commands.md` records `command: none`.

## Evidence

None recorded.

## Merge danger

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverTime` gets the same response as before. The new import of `datetime` in `schema.py` shadows no existing name there.

A probe on 2026-11-13 in the backend container built a `Query` with only this resolver and ran it in memory, writing nothing in the repo. `{ serverTime }` returned `2026-11-13T06:43:19.505831+00:00`, so Strawberry exposes `server_time` as `serverTime`. `{ serverTime { x } }` returned a validation error. The probe did not load `CodedErrors`, so the `BAD_REQUEST` code stays covered by the existing `health` test of the same shape and by test 4 here.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, and `serverTime`:

- `apps/backend/app/main.py` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- The four existing backend test files post only their own queries. Breakdown item 3 reruns all 18.
- `apps/frontend` sends `appInfo` only. Its next codegen run adds `serverTime` to the generated `Query` type, and no frontend code reads it.

## Handover checklist

- [x] Acceptance criteria · Evidence: all five criteria ticked above, each with a passing test
- [x] Lint, type check, tests, build · Evidence: the commands under Tests exit 0 for backend and frontend, and no build command exists
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared with no open 🔴 finding, and `review-gate.sh` exited 0
- [x] Tests for new behavior · Evidence: four tests in `apps/backend/tests/test_server_time.py` cover the new field
- [x] Secrets · Evidence: `git diff 3e8b48f HEAD --name-only` lists no `.env` file. The only credential-shaped string is the dummy `hunter2` URL for a closed port in `test_server_time.py:11`, copied from `test_health.py`
- [x] Documentation · Evidence: no `knowledge-base/` page lists GraphQL fields and the repo has no README, so nothing needs an update

## Decisions made without asking

- The test for criterion 4 (`test_server_time_with_a_sub_selection_reports_bad_request`) passed on its first run, before the field existed, as the plan's Answered up front predicted. It is kept as the requirement states it.
- The two fixtures `client` and `unreachable_database` are repeated from `test_health.py`, because no `conftest.py` exists and one is outside the scope. Undo: move them to a `conftest.py` in a later task.

## Knowledge base updates

None. `diff-scope.sh` lists two backend files, and no `knowledge-base/` page contradicts them or falls short of them. `kb-pointer-check.sh` reported no broken pointer.

## Rollback

Two-way. Revert the commit. `serverTime` leaves the schema and nothing else depends on it.

## Deployment

None.

## Open items

- Test Result: 🟡 (design) `apps/backend/tests/test_server_time.py:11`: `UNREACHABLE_URL` and the `client` and `unreachable_database` fixtures copy `apps/backend/tests/test_health.py:10-24`, so a change must be made in both files. A `conftest.py` removes the copy and was outside the scope.
