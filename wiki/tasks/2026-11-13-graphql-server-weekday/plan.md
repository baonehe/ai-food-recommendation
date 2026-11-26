# Plan for graphql-server-weekday

> [!SUCCESS] Approved
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk `low` · Requirement `420252613 3940`

## Agreed scope

- Files: `apps/backend/app/graphql/schema.py` and a new `apps/backend/tests/test_server_weekday.py`.
- In scope: a `Query.serverWeekday: String!` field that returns the English name of the current UTC weekday from a constant tuple, and tests for it.
- Out of scope: any frontend use of the field, a codegen rerun, a REST endpoint, a time zone other than UTC, a change to `serverTime` or `serverDate`, authentication, and a GraphQL enum type.

## Options considered

### Option A: a constant tuple of names

Add a module constant `WEEKDAY_NAMES` with the seven English names, Monday first, and `def server_weekday(self) -> str` in `Query` that returns `WEEKDAY_NAMES[datetime.now(UTC).weekday()]`. `datetime.weekday()` numbers Monday as 0, so the index matches the tuple. Two files change and the value never depends on the host locale.

### Option B: `strftime("%A")`

Return `datetime.now(UTC).strftime("%A")`. It is one line, but `%A` follows the host's `LC_TIME`, so a host with another locale returns `Montag` or a non-English name, which breaks the requirement that the name is English. Setting the locale in the service would add a global side effect.

### Recommendation

Option A, because only a fixed tuple guarantees English names on every host.

## Breakdown

1. Write four tests in `apps/backend/tests/test_server_weekday.py`, one for each of the first four acceptance criteria: a name-set test, a before-or-after test, an unreachable database test, and a sub-selection test. Run them on the base. The first three fail with `Cannot query field 'serverWeekday' on type 'Query'`. The sub-selection test passes already, because the base answers `{ serverWeekday { x } }` with `data` null and `BAD_REQUEST` for the unknown field, so record that first run in `progress.md`.
2. Add `WEEKDAY_NAMES` and the `server_weekday` field to `Query` in `apps/backend/app/graphql/schema.py`. `UTC` and `datetime` are already imported there. Watch all four tests pass.
3. Run the full backend suite. It passes with 30 tests: the 26 that pass on the base, which cover criterion 5, and the 4 new ones.
4. Run the lint and type check lines for the backend from `knowledge-base/operations/commands.md`: `ruff check`, `ruff format --check`, and `mypy app`. All pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_server_weekday.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:39-60`: the `Query` class and its `@strawberry.field` resolvers with a return type hint. Put `server_weekday` after `server_date`.
- `apps/backend/app/graphql/schema.py:11-29`: `CodedErrors` already maps a validation error to `BAD_REQUEST`, so criterion 4 needs no change in the schema.
- `apps/backend/tests/test_server_date.py:11-13`: the query string, `UNREACHABLE_URL`, and a compiled pattern as module constants. Use a query constant and `UNREACHABLE_URL`, and a tuple of expected names in place of the pattern.
- `apps/backend/tests/test_server_date.py:16-18`: the `client` fixture that wraps `app` in a `TestClient`.
- `apps/backend/tests/test_server_date.py:21-27`: the `unreachable_database` fixture that points `DATABASE_URL` at a closed port and clears `get_engine`.
- `apps/backend/tests/test_server_date.py:42-48`: the before and after readings of `datetime.now(UTC).date()` around one request.
- `apps/backend/tests/test_server_date.py:51-57`: a test that uses `unreachable_database` and posts a query.
- `apps/backend/tests/test_server_date.py:60-65`: the sub-selection test that expects `BAD_REQUEST`.

## Blast radius

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverWeekday` gets the same response as before. The new module constant `WEEKDAY_NAMES` shadows no name in `schema.py`, which a read of the file on 2026-11-13 confirmed.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, and `serverWeekday`:

- `apps/backend/app/main.py:7` imports `schema` and mounts it at `/graphql` on line 20. It reads no field, so it is unaffected.
- The six existing backend test files post only their own queries. Breakdown item 3 reruns all 26 tests, which printed `26 passed` on 2026-11-13.
- `apps/frontend` sends `appInfo` only. Its next codegen run adds `serverWeekday` to the generated `Query` type, and no frontend code reads it.

## Answered up front

- Tests: `docker compose exec backend uv run pytest` runs the main checkout's code, because the task works in the main checkout. On the base it printed `26 passed` on 2026-11-13.
- Unused code: keep
- Questions the build may raise: The sub-selection test passes before the field exists. Keep it as the requirement states it and record its passing first run in `progress.md`. The before-or-after test takes `WEEKDAY_NAMES`-independent expectations from its own tuple in the test file, so it does not import the constant it checks, and it holds when the run crosses midnight UTC. The tests assert no message text.

## Test seams

- `POST /graphql` through `TestClient(app)`. It catches a wrong field name or type, a name outside the seven, an off-by-one index such as Sunday first, a weekday taken in the server's local zone, a resolver that touches the database, and an error that is not mapped to `BAD_REQUEST`. It misses the deployed service, the server clock itself, and the frontend client. A local-zone weekday differs from the UTC weekday only when the host zone is not UTC, so the test catches that fault only on such a host. It also does not pin all seven index-to-name pairs, because pinning them needs a clock seam, which the requirement rules out.

## Risks

- Risk `low`: one added field, one constant, and one test file, with a local revert.
- `test_server_weekday.py` repeats the `client` and `unreachable_database` fixtures of `test_server_date.py`, because no `conftest.py` exists and one is outside the scope. The reviewer may raise it as a 🟡 or 🟢 finding.
- A before-or-after test on the real clock fails if the host clock steps backward across a date boundary during the call. That is rare, and the test does not guard against it.
- An index error in `WEEKDAY_NAMES`, such as Sunday first, passes every test on a day when the two names agree by chance. The before-or-after test reads the same weekday through its own tuple, so a wrong order in the plan's tuple and a different order in the test's tuple differ on six of seven days.

## Rollback

Revert the commit. `serverWeekday` leaves the schema and nothing else depends on it.
