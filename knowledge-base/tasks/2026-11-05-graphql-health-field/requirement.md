# graphql-health-field

> [!SUCCESS] Agreed
> Created `2026-11-05` · Updated `2026-11-05` · Kind `feature`

## What the client asked for

Thêm task mới: feature thêm GraphQL query field health trả về "ok" trong apps/backend/app/graphql/schema.py, có test trong apps/backend/tests/.

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `health` of type `String!` that returns the string `ok`. The resolver reads nothing from the database and calls no service, so it answers while Postgres is down. It is a liveness check for the service, such as a hand check or a Render probe, and the frontend does not use it. The tests live in a new file under `apps/backend/tests/`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ health }` returns HTTP 200 and `data.health` equal to `ok`.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.health` equal to `ok` and no `errors`.
- [ ] The query `{ health { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The 9 tests in `apps/backend/tests/test_app_info.py` still pass.

## Out of scope

- Any use of `health` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the new field yet.
- A `healthcheck` for the `backend` service in `docker-compose.yml`.
- A REST `/health` endpoint.
- A database readiness check. If one is needed, it is a separate field.
- Authentication on the field.

## Open questions

None.

## Questions asked

- Q1: What is `health` for? Answer: a liveness check for the service. The frontend does not use it in this task.
- Q2: Does `health` touch the database? Answer: no. It returns `ok` without a database access, so it still answers when Postgres is down.
- Q3: Name and type? Answer: field `health` of type `String!`, resolved by `def health(self) -> str` in `Query` next to `app_info`, with no service.
- Q4: What does done look like? Answer: the four acceptance criteria above, each with a test.
- Q5: What is not included? Answer: the five items under Out of scope.
- Q6: Where does the test live? Answer: a new `apps/backend/tests/test_health.py` that uses `TestClient(app)` like `test_app_info.py`. The scope is `schema.py` and this file.
- Q7: How are the tests run inside the worktree `feat-graphql-health`? Answer: through a one-off backend container that mounts the worktree's `apps/backend`, on the compose network of the running `db` service, as the base run of the previous task did. `docker compose exec backend` would run the main checkout's code.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. The `ARCHITECTURE.md` boundary that a resolver holds no business logic is met, because the resolver returns a constant.
