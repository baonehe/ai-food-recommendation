# Plan for graphql-server-time

> [!SUCCESS] Approved
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk `low` · Requirement `3591448085 2874`

## Agreed scope

- Files: `apps/backend/app/graphql/schema.py` and a new `apps/backend/tests/test_server_time.py`.
- In scope: a `Query.serverTime: String!` field that returns `datetime.now(UTC).isoformat()`, and tests for it.
- Out of scope: any frontend use of the field, a codegen rerun, a REST endpoint, a time zone other than UTC, clock synchronisation, and authentication.

## Options considered

### Option A: a resolver that reads the clock

Add `def server_time(self) -> str` to `Query` in `schema.py`, decorated with `@strawberry.field` and returning `datetime.now(UTC).isoformat()`. Strawberry exposes it as `serverTime`. Two files change and no layer is added. The tests assert a range around the call, so no clock seam is needed.

### Option B: the `DateTime` scalar

Return `datetime` from the resolver and let Strawberry's `DateTime` scalar serialize it. The field type becomes `DateTime!`, and the frontend codegen would map it to `any` until a scalar mapping is configured. It adds a decision the task does not need.

### Recommendation

Option A, because `String!` keeps the field as plain as `health` and leaves the frontend codegen output unchanged.

## Breakdown

1. Write four tests in `apps/backend/tests/test_server_time.py`, one for each of the first four acceptance criteria. Run them on the base. The tests for criteria 1 to 3 fail with `Cannot query field 'serverTime' on type 'Query'`. The test for criterion 4 passes already, because the base answers `{ serverTime { x } }` with `data` null and `BAD_REQUEST` for the unknown field.
2. Add the `server_time` field to `Query` in `apps/backend/app/graphql/schema.py` and import `UTC` and `datetime` from `datetime`. Watch all four tests pass.
3. Run the full backend suite. It passes with 22 tests: the 18 that pass on the base, which cover criterion 5, and the 4 new ones.
4. Run the lint and type check lines for the backend from `knowledge-base/operations/commands.md`. Both pass.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_server_time.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:37-50`: the `Query` class and its `@strawberry.field` resolvers with a return type hint. Put `server_time` after `health`.
- `apps/backend/app/graphql/schema.py:13-29`: `CodedErrors` already maps a validation error to `BAD_REQUEST`, so criterion 4 needs no change in the schema.
- `apps/backend/tests/test_health.py:9-10`: the query string and `UNREACHABLE_URL` as module constants.
- `apps/backend/tests/test_health.py:13-15`: the `client` fixture that wraps `app` in a `TestClient`.
- `apps/backend/tests/test_health.py:18-24`: the `unreachable_database` fixture that points `DATABASE_URL` at a closed port and clears `get_engine`.
- `apps/backend/tests/test_health.py:34-38`: a test that uses `unreachable_database` and posts a query.
- `apps/backend/tests/test_health.py:41-46`: the sub-selection test that expects `BAD_REQUEST`.

## Blast radius

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverTime` gets the same response as before. The new import of `datetime` in `schema.py` shadows no existing name there.

A probe on 2026-11-13 in the backend container built a `Query` with only this resolver and ran it in memory, writing nothing in the repo. `{ serverTime }` returned `2026-11-13T06:43:19.505831+00:00`, so Strawberry exposes `server_time` as `serverTime`. `{ serverTime { x } }` returned a validation error. The probe did not load `CodedErrors`, so the `BAD_REQUEST` code stays covered by the existing `health` test of the same shape and by test 4 here.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, and `serverTime`:

- `apps/backend/app/main.py` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- The four existing backend test files post only their own queries. Breakdown item 3 reruns all 18.
- `apps/frontend` sends `appInfo` only. Its next codegen run adds `serverTime` to the generated `Query` type, and no frontend code reads it.

## Answered up front

- Unused code: keep
- Tests: `docker compose exec backend uv run pytest` runs the main checkout's code, because the task works in the main checkout. On the base it printed `18 passed` on 2026-11-13.
- Questions the build may raise: The test for criterion 4 passes before the field exists. Keep it as the requirement states it and record its passing first run in `progress.md`. The range test compares `before <= parsed <= after` with timezone-aware values from `datetime.now(UTC)`, and it asserts no message text.

## Test seams

- `POST /graphql` through `TestClient(app)`. It catches a wrong field name, type, or format, a naive timestamp, a resolver that touches the database, and an error that is not mapped to `BAD_REQUEST`. It misses the deployed service, the server clock itself, and the frontend client.

## Risks

- Risk `low`: one added field and one test file, with a local revert.
- `test_server_time.py` repeats the `client` and `unreachable_database` fixtures of `test_health.py`, because no `conftest.py` exists and one is outside the scope. The reviewer may raise it as a 🟢 finding.
- A range test on the real clock fails if the host clock steps backward during the call. That is rare, and the test does not guard against it.

## Rollback

Revert the commit. `serverTime` leaves the schema and nothing else depends on it.
