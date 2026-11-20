# Plan for graphql-server-month

> [!SUCCESS] Approved
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk `high` · Requirement `2500735929 3824`

## Agreed scope

- Files: `apps/backend/app/graphql/schema.py` and a new `apps/backend/tests/test_server_month.py`.
- In scope: a `Query.serverMonth: String!` field that returns the English name of the current UTC month from a constant tuple, and tests for it.
- Out of scope: any frontend use of the field, a codegen rerun, a REST endpoint, a time zone other than UTC, a change to `serverTime`, `serverDate`, or `serverWeekday`, authentication, a GraphQL enum type, and a numeric month.
- No `conftest.py` is added, so the `client` and `unreachable_database` fixtures are copied from `test_server_weekday.py`.
- The user answered yes to Q1 on 2026-11-17.

## Options considered

### Option A: a constant tuple of names

Add a module constant `MONTH_NAMES` with the twelve English names, January first, after `WEEKDAY_NAMES`, and `def server_month(self) -> str` in `Query` that returns `MONTH_NAMES[datetime.now(UTC).month - 1]`. `datetime.month` numbers January as 1, so the index subtracts one. Two files change and the value never depends on the host locale.

### Option B: `strftime("%B")`

Return `datetime.now(UTC).strftime("%B")`. It is one line, but `%B` follows the host's `LC_TIME`, so a host with a French locale returns `novembre` in place of `November`. That breaks the requirement that the name is English. Setting the locale in the service would add a global side effect.

### Recommendation

Option A, because only a fixed tuple guarantees English names on every host, and it matches how `serverWeekday` reads `WEEKDAY_NAMES`.

## Breakdown

1. Write four tests in `apps/backend/tests/test_server_month.py`, one for each of the first four acceptance criteria: a name-set test, a before-or-after test, an unreachable database test, and a sub-selection test. Run them on the base. The first three fail with `Cannot query field 'serverMonth' on type 'Query'`. The sub-selection test passes already, because the base answers `{ serverMonth { x } }` with `data` null and `BAD_REQUEST` for the unknown field, so record that first run in `progress.md`.
2. Add `MONTH_NAMES` after `WEEKDAY_NAMES` and the `server_month` field after `server_weekday` in `Query` in `apps/backend/app/graphql/schema.py`. `UTC` and `datetime` are already imported there. Watch all four tests pass.
3. Run the full backend suite. It passes with 34 tests: the 30 that pass on the base, which cover criterion 5, and the 4 new ones.
4. Run the backend lint and type checks from the `check:` line of `knowledge-base/operations/commands.md`: `docker compose exec backend uv run ruff check`, `docker compose exec backend uv run ruff format --check`, and `docker compose exec backend uv run mypy app`. All three pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_server_month.py
- `README.md`
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:10-18`: the `WEEKDAY_NAMES` module constant, one name per line. Put `MONTH_NAMES` right after it in the same shape.
- `apps/backend/app/graphql/schema.py:72-74`: the `server_weekday` resolver with `@strawberry.field` and a `-> str` hint. Put `server_month` right after it.
- `apps/backend/app/graphql/schema.py:25-41`: `CodedErrors` already maps a validation error to `BAD_REQUEST`, so criterion 4 needs no change in the schema.
- `apps/backend/tests/test_server_weekday.py:10-20`: the query string, `UNREACHABLE_URL`, and the tuple of expected names as module constants. Use `SERVER_MONTH_QUERY` and a twelve-name `EXPECTED_NAMES`.
- `apps/backend/tests/test_server_weekday.py:23-34`: the `client` fixture and the `unreachable_database` fixture that points `DATABASE_URL` at a closed port and clears `get_engine`.
- `apps/backend/tests/test_server_weekday.py:37-53`: the name-set test and the before-and-after readings around one request. Read `datetime.now(UTC).month - 1` in place of `.weekday()`.
- `apps/backend/tests/test_server_weekday.py:56-64`: a test that uses `unreachable_database` and posts a query.
- `apps/backend/tests/test_server_weekday.py:67-72`: the sub-selection test that expects `BAD_REQUEST`.

## Blast radius

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverMonth` gets the same response as before. The new module constant `MONTH_NAMES` shadows no name in `schema.py`, which a read of the file on 2026-11-17 confirmed.

Dependents found by searching `apps/backend/app`, `apps/backend/tests`, and `apps/frontend/src` for `graphql.schema`, `from app.graphql`, `serverMonth`, and `server_month` on 2026-11-17:

- `apps/backend/app/main.py` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- The seven existing backend test files post only their own queries. Breakdown item 3 reruns all 30 tests, which printed `30 passed` on 2026-11-17.
- `apps/frontend/src` has no `serverMonth`. Its next codegen run adds `serverMonth` to the generated `Query` type, and no frontend code reads it.

## Answered up front

- Tests: `docker compose exec backend uv run pytest` runs the main checkout's code, because the task works in the main checkout. On the base it printed `30 passed in 2.84s` on 2026-11-17. The full-suite line in `knowledge-base/operations/commands.md:16` also runs `docker compose exec frontend npm test`, which this task skips because it changes no frontend file.
- Unused code: keep
- Questions the build may raise: The sub-selection test passes before the field exists. Keep it as the requirement states it and record its passing first run in `progress.md`. The before-or-after test takes its expected names from its own tuple in the test file, so it does not import the constant it checks, and it holds when the run crosses a month boundary in UTC. The tests assert no message text.

## Test seams

- `POST /graphql` through `TestClient(app)`. It catches a wrong field name or type, a name outside the twelve, an off-by-one index such as a missing `- 1`, a month taken in the server's local zone, a resolver that touches the database, and an error that is not mapped to `BAD_REQUEST`. It misses the deployed service, the server clock itself, and the frontend client. A local-zone month differs from the UTC month only near a month boundary on a host whose zone is not UTC, so the test rarely catches that fault. It also does not pin all twelve index-to-name pairs, because pinning them needs a clock seam, which the requirement rules out.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

- Risk `high`: `schema.py` sits under `/graphql/`, which the Review triggers in `CONVENTIONS.md` map to the `api` and `security` domains, and both are in `risky-domains.txt`. The change is one additive field, one constant, and one test file, with a local revert. On the `api` side, `serverMonth` joins the public GraphQL contract, and a later rename or type change breaks any client that selects it. On the `security` side, the field needs no authentication, like `serverDate`, and it exposes no fact `serverDate` does not already expose.
- `test_server_month.py` repeats the `client` and `unreachable_database` fixtures of `test_server_weekday.py`, because no `conftest.py` exists and one is outside the scope. The reviewer may raise it as a 🟡 or 🟢 finding.
- A before-or-after test on the real clock fails if the host clock steps backward across a month boundary during the call. That is rare, and the test does not guard against it.
- An order error in `MONTH_NAMES` passes the name-set test, but the before-or-after test reads the month through its own tuple in the test file, so a wrong order in either tuple fails it on every month where the two disagree.

## Rollback

Revert the commit. `serverMonth` leaves the schema and nothing else depends on it.
