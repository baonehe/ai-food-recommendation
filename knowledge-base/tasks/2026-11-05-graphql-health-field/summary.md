# Summary of 2026-11-05-graphql-health-field

> [!NOTE] Draft
> Created `2026-11-05` · Updated `2026-11-05`

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a `health` field of type `String!` that returns `"ok"`. The resolver is a Strawberry `@strawberry.field` that reads nothing from the database and calls no service, so it answers while Postgres is down. The new `apps/backend/tests/test_health.py` posts to `/graphql` through `TestClient(app)` with three tests, one for each of the first three acceptance criteria.

```text
apps/backend/
  app/graphql/schema.py     + Query.health(self) -> str   returns "ok"
  tests/test_health.py      new, 3 tests
```

Read the two files closely. The diff in `schema.py` is four lines. In `test_health.py`, the test for the sub-selection query passed on its first run against the base, because the base already answers an unknown field with `data` null and `BAD_REQUEST`. It guards the field's type and does not assert the message text.

## Why

The service has no way to check that it is alive without going through `appInfo`, which needs the database. A hand check or a Render probe needs a field that answers when Postgres is down. Without it, a database outage looks the same as a dead service.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ health }` returns HTTP 200 and `data.health` equal to `ok`. · Evidence: `test_health_returns_ok` in `apps/backend/tests/test_health.py`, passed in the 12-test run below
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.health` equal to `ok` and no `errors`. · Evidence: `test_health_returns_ok_when_the_database_refuses_connections`, which asserts the whole body equals `{"data": {"health": "ok"}}`, passed in the 12-test run below
- [x] The query `{ health { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_health_with_a_sub_selection_reports_bad_request`, passed in the 12-test run below
- [x] The 9 tests in `apps/backend/tests/test_app_info.py` still pass. · Evidence: `uv run pytest -q tests/test_app_info.py` printed `9 passed in 2.74s`

## Tests

Command, run on 2026-11-05 in a one-off backend container that mounts the worktree's `apps/backend` at `/app`.

```text
docker compose -f /home/baotdg/source/workspace/ai-food-recommendation/docker-compose.yml run --rm --no-deps -v /home/baotdg/orca/workspaces/ai-food-recommendation/feat-graphql-health/apps/backend:/app backend uv run pytest -q
```

Result: `12 passed in 2.74s`, which is the 9 tests in `test_app_info.py` and the 3 in `test_health.py`. `docker compose exec backend` would run the main checkout's code, so it was not used.

Not tested. The deployed service and a Render probe were not called, because the task adds no probe configuration. The frontend client was not tested, because the frontend does not use `health` yet. Lint, type check, and build were not run, because `knowledge-base/operations/commands.md` records no command for them.

## Evidence

None recorded.

## Merge danger

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `health` gets the same response as before.

A run on 2026-11-05 proved it in a one-off container that built `Query` plus `health` in memory. `{ appInfo { schemaVersion } }` returned the same `data` and `errors` from both schemas. With an unreachable database, `{ health }` returned `ok` with no errors, while `appInfo` returned `DATABASE_UNAVAILABLE`.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, `app_info`, and `appInfo`:

- `apps/backend/app/main.py:7,16` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- `apps/backend/tests/test_app_info.py` posts only `appInfo` and invalid queries. Breakdown item 3 reruns all 9 tests.
- `apps/frontend/src/app/page.tsx:39` and `page.test.tsx` send only `{ appInfo { schemaVersion } }`. The run above covers that query.
- `apps/frontend/src/gql/graphql.ts` does not exist in any commit. The planned task `2026-11-03-frontend-typed-query` creates it with a codegen that reads the live schema. Once both tasks merge, its next codegen run adds `health` to the generated `Query` type, and no frontend code reads it.

## Handover checklist

- [x] Acceptance criteria · Evidence: all four criteria above are ticked with a passing test
- [ ] Lint, type check, tests, build · Not verified: tests pass (`12 passed`), but `operations/commands.md` records no lint, type check, or build command, so none ran
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared in round 1 and holds no open 🔴 finding
- [x] Tests for new behavior · Evidence: `health` has three tests in `apps/backend/tests/test_health.py`
- [x] Secrets · Evidence: `git status --short` lists only `schema.py`, `test_health.py`, and task files, and no `.env` file. The only credential-shaped string is the fake URL `nobody:hunter2@127.0.0.1:1`, copied from `test_app_info.py`
- [x] Documentation · Evidence: no README, API doc, or ADR describes the schema's fields, so none needs an edit

## Decisions made without asking

- Item 1 first run on the base: `test_health_returns_ok` and `test_health_returns_ok_when_the_database_refuses_connections` failed with `Cannot query field 'health' on type 'Query'`. `test_health_with_a_sub_selection_reports_bad_request` passed on its first run, as plan.md predicts, because the base answers an unknown field with `data` null and `BAD_REQUEST`. The test is kept as the requirement states it and does not assert the message text.

## Knowledge base updates

One patch, deferred to `/b-knowledge`. `kb-pointer-check.sh` found no broken pointer, and no `api/` page exists to update for the new field.

- Deferred · `knowledge-base/operations/commands.md`, under "The command for the full suite, and for a single file or test". Add after the `single file or test` line.

```text
    full suite in a git worktree: docker compose -f <main checkout>/docker-compose.yml run --rm --no-deps -v <worktree>/apps/backend:/app backend uv run pytest -q
```

Reason for the patch. `docker compose exec backend` runs the main checkout's code, so a worktree run needs the one-off container above. Without the line, a test of a new field fails for the wrong reason.

## Rollback

Two-way. Revert the commit. `health` leaves the schema and nothing else depends on it.

## Deployment

None.

## Open items

- Test Result: Lint, type check, and build were not run, because `operations/commands.md` records no command for them.
- Test Result: The deployed service was not called, so no Render probe or hand check on `health` is verified.
- Test Result: Open 🟡 finding (design) at `apps/backend/tests/test_health.py:10-24`. `UNREACHABLE_URL`, the `client` fixture, and the `unreachable_database` fixture are copied from `test_app_info.py:14-28`. A shared `apps/backend/tests/conftest.py` would hold one copy, and it fits a follow-up task because it is outside this task's scope.
