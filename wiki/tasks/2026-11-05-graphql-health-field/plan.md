# Plan for graphql-health-field

> [!SUCCESS] Approved
> Created `2026-11-05` · Updated `2026-11-05` · Kind `feature` · Requirement `1046902742 3030`

## Options considered

### Option A: a resolver that returns a constant

The data shape is one scalar field, `Query.health: String!`, whose value is always `ok`. No new type, no state, and no argument. Add `def health(self) -> str` to the `Query` class in `schema.py`, decorated with `@strawberry.field`, returning `"ok"`. Two files change and no layer is added. The resolver holds no business logic, because it returns a constant.

### Option B: a service that returns `ok`

Add `app/services/health.py` with a function that returns `"ok"`, and have the resolver call it, as `app_info` calls `get_schema_version`. It adds a third file and a layer that holds no logic, and the scope grows from 2 files to 3.

### Recommendation

Option A, because the service layer in `ARCHITECTURE.md` is for business logic and this field has none.

## Breakdown

1. Write three tests in `apps/backend/tests/test_health.py`, one for each of the first three acceptance criteria. Run them on the base. The tests for criteria 1 and 2 fail with `Cannot query field 'health' on type 'Query'`. The test for criterion 3 passes already, because the base answers `{ health { x } }` with `data` null and `BAD_REQUEST` for the unknown field. That was measured on 2026-11-05.
2. Add the `health` field to `Query` in `apps/backend/app/graphql/schema.py`, and watch all three tests pass.
3. Run the full backend suite. It passes with 12 tests: the 9 in `test_app_info.py`, which cover criterion 4, and the 3 new ones.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_health.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:37-46`: the `Query` class and its `@strawberry.field` resolver with a return type hint. Put `health` after `app_info`.
- `apps/backend/app/graphql/schema.py:13-29`: `CodedErrors` already maps a validation error to `BAD_REQUEST`, so criterion 3 needs no change in the schema.
- `apps/backend/tests/test_app_info.py:13-14`: the query string and `UNREACHABLE_URL` as module constants.
- `apps/backend/tests/test_app_info.py:17-19`: the `client` fixture that wraps `app` in a `TestClient`.
- `apps/backend/tests/test_app_info.py:22-28`: the `unreachable_database` fixture that points `DATABASE_URL` at a closed port and clears `get_engine`.
- `apps/backend/tests/test_app_info.py:43-53`: a test that uses `unreachable_database`, posts a query, and reads `errors[].extensions.code`.
- `apps/backend/tests/test_app_info.py:88-92`: the invalid query test that expects `BAD_REQUEST`.

## Blast radius

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `health` gets the same response as before.

A run on 2026-11-05 proved it in a one-off container that built `Query` plus `health` in memory. `{ appInfo { schemaVersion } }` returned the same `data` and `errors` from both schemas. With an unreachable database, `{ health }` returned `ok` with no errors, while `appInfo` returned `DATABASE_UNAVAILABLE`.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, `app_info`, and `appInfo`:

- `apps/backend/app/main.py:7,16` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- `apps/backend/tests/test_app_info.py` posts only `appInfo` and invalid queries. Breakdown item 3 reruns all 9 tests.
- `apps/frontend/src/app/page.tsx:39` and `page.test.tsx` send only `{ appInfo { schemaVersion } }`. The run above covers that query.
- `apps/frontend/src/gql/graphql.ts` does not exist in any commit. The planned task `2026-11-03-frontend-typed-query` creates it with a codegen that reads the live schema. Once both tasks merge, its next codegen run adds `health` to the generated `Query` type, and no frontend code reads it.

## Answered up front

- Unused code: keep
- Tests: `docker compose exec backend uv run pytest` runs the main checkout's code. Inside the worktree, run `docker compose -f /home/baotdg/source/workspace/ai-food-recommendation/docker-compose.yml run --rm --no-deps -v /home/baotdg/orca/workspaces/ai-food-recommendation/feat-graphql-health/apps/backend:/app backend uv run pytest -q`. It is a one-off backend container on the network of the running `db` service, with the worktree's `apps/backend` mounted at `/app`. On the base it printed `9 passed`.
- Base: `17c8717`, the head of `chore/upgrade-baoos` where `feat/graphql-health` starts. `base-ref.sh` prints it from the worktree's `baoos.base`.
- Questions the build may raise: The test for criterion 3 passes before the field exists. Keep it as the requirement states it, with `data` null and code `BAD_REQUEST`, and record its passing first run in `progress.md`. It does not assert the message text, because that wording comes from graphql-core.

## Test seams

- `POST /graphql` through `TestClient(app)`. It catches a wrong field name, type, or value, an error that is not mapped to `BAD_REQUEST`, and a resolver that touches the database. It misses the deployed service and the frontend client.

## Risks

- `test_health.py` repeats the `client` and `unreachable_database` fixtures of `test_app_info.py`, because no `conftest.py` exists and one is outside the scope. The reviewer may raise it as a 🟢 finding.
- The test run must mount the worktree. `docker compose exec backend` runs the main checkout's code, where the tests for criteria 1 and 2 fail for the wrong reason. A run on 2026-11-05 read `/proc/self/mountinfo` in the one-off container and showed the worktree path at `/app`.
- The one-off container shares the `backend_venv` volume with the running backend. `uv run` syncs from the same `uv.lock`, so it installs nothing new.

## Rollback

Revert the commit. `health` leaves the schema and nothing else depends on it.
