# Plan for graphql-server-year

> [!SUCCESS] Approved
> Created `2026-11-16` · Updated `2026-11-16` · Kind `feature` · Risk `low` · Requirement `2907291910 3352`

## Agreed scope

- Files: `apps/backend/app/graphql/schema.py` and a new `apps/backend/tests/test_server_year.py`.
- In scope: a `Query.serverYear: Int!` field that returns the current UTC year as an integer, and tests for it.
- Out of scope: any frontend use of the field, a codegen rerun, a REST endpoint, a time zone other than UTC, a change to `serverTime`, `serverDate`, or `serverWeekday`, and authentication.

## Options considered

### Option A: `datetime.now(UTC).year`

Add `def server_year(self) -> int` to `Query` that returns `datetime.now(UTC).year`. `datetime` and `UTC` are already imported in `schema.py`. The return type `int` makes Strawberry publish the field as `Int!`. One file changes for the code, and the value follows the UTC clock on every host.

### Option B: `date.today().year`

It reads the host's local time zone, so a host that is not on UTC returns the previous or next year for up to 14 hours around 1 January. That breaks the requirement that the year is the UTC year, and the fix would be the `datetime.now(UTC)` call of Option A.

### Recommendation

Option A, because only a read of the UTC clock matches the requirement on every host.

## Breakdown

1. Write four tests in `apps/backend/tests/test_server_year.py`, one for each of the first four acceptance criteria: a type test, a before-or-after test, an unreachable database test, and a sub-selection test. Run them on the base. The first three fail with `Cannot query field 'serverYear' on type 'Query'`. The sub-selection test passes already, because the base answers `{ serverYear { x } }` with `data` null and `BAD_REQUEST` for the unknown field, so record that first run in `progress.md`.
2. Add the `server_year` field to `Query` in `apps/backend/app/graphql/schema.py`, after `server_weekday`. Watch all four tests pass.
3. Run the full backend suite. It passes with 34 tests: the 30 that pass on the base, which cover criterion 5, and the 4 new ones.
4. Run the lint and type check lines for the backend from `knowledge-base/operations/commands.md`: `ruff check`, `ruff format --check`, and `mypy app`. All pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_server_year.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:49-74`: the `Query` class and its `@strawberry.field` resolvers with a return type hint. Put `server_year` after `server_weekday`.
- `apps/backend/app/graphql/schema.py:21-41`: `CodedErrors` already maps a validation error to `BAD_REQUEST`, so criterion 4 needs no change in the schema.
- `apps/backend/tests/test_server_date.py:11-12`: the query string and `UNREACHABLE_URL` as module constants.
- `apps/backend/tests/test_server_date.py:16-18`: the `client` fixture that wraps `app` in a `TestClient`.
- `apps/backend/tests/test_server_date.py:21-27`: the `unreachable_database` fixture that points `DATABASE_URL` at a closed port and clears `get_engine`.
- `apps/backend/tests/test_server_date.py:42-48`: the before and after readings of `datetime.now(UTC)` around one request. Compare `.year` of each reading.
- `apps/backend/tests/test_server_date.py:51-57`: a test that uses `unreachable_database` and posts a query.
- `apps/backend/tests/test_server_date.py:60-65`: the sub-selection test that expects `BAD_REQUEST`.

## Blast radius

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverYear` gets the same response as before. The change adds no module constant and no import.

Dependents found on 2026-11-16 by searching `apps/backend/app`, `apps/backend/tests`, and `apps/frontend/src` for `graphql/schema`, `from app.graphql`, `serverYear`, and `server_year`:

- `apps/backend/app/main.py:7` imports `schema` and mounts it at `/graphql` on line 20. It reads no field, so it is unaffected.
- The seven existing backend test files post only their own queries. Breakdown item 3 reruns all 30 tests, which printed `30 passed` on 2026-11-16 before the change.
- `apps/frontend` sends `appInfo` only, and the search found no use of `serverYear`. Its next codegen run adds `serverYear` to the generated `Query` type, and no frontend code reads it.

## Answered up front

- Tests: `docker compose exec backend uv run pytest` runs the main checkout's code, because the task works in the main checkout. On the base it printed `30 passed` on 2026-11-16.
- Unused code: keep
- Questions the build may raise: The sub-selection test passes before the field exists. Keep it as the requirement states it and record its passing first run in `progress.md`. `isinstance(True, int)` is true in Python, so the type test checks `type(value) is int` and a boolean fails it. The before-or-after test reads the year from the real clock on both sides of the request, so it holds when the run crosses midnight UTC on 31 December. The tests assert no message text.

## Test seams

- `POST /graphql` through `TestClient(app)`. It catches a wrong field name or type, a string in place of an integer, a year read in the server's local zone only when the host zone is not UTC, a resolver that touches the database, and an error that is not mapped to `BAD_REQUEST`. It misses the deployed service, the server clock itself, and the frontend client. It does not pin one specific year, because pinning needs a clock seam, which the requirement rules out.

## Risks

- Risk `low`: one added field and one test file, with a local revert.
- `test_server_year.py` repeats the `client` and `unreachable_database` fixtures of `test_server_date.py` and `test_server_weekday.py`, because no `conftest.py` exists and one is outside the scope. The reviewer may raise it as a 🟡 or 🟢 finding.
- A before-or-after test on the real clock fails if the host clock steps backward across a year boundary during the call. That is rare, and the test does not guard against it.

## Rollback

Revert the commit. `serverYear` leaves the schema and nothing else depends on it.
