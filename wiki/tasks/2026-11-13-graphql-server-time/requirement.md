# graphql-server-time

> [!SUCCESS] Agreed
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk ``

## What the client asked for

Thêm một field GraphQL serverTime vào backend, trả về thời gian UTC hiện tại theo ISO 8601, có test.

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `serverTime` of type `String!`, resolved by `def server_time(self) -> str` next to `health`. It returns `datetime.now(UTC).isoformat()`, such as `2026-11-13T10:15:30.123456+00:00`. The resolver reads nothing from the database and calls no service, so it answers while Postgres is down. The frontend does not use it in this task. The tests live in a new file `apps/backend/tests/test_server_time.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ serverTime }` returns HTTP 200 and `data.serverTime` is a string that `datetime.fromisoformat` parses.
- [ ] The parsed value has a timezone with a zero UTC offset, and it lies between two readings of `datetime.now(UTC)` taken before and after the request.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverTime` and no `errors`.
- [ ] The query `{ serverTime { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`) still pass.

## Out of scope

- Any use of `serverTime` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the new field yet.
- A REST endpoint for the time.
- A time zone other than UTC.
- Clock synchronisation (NTP) and any check of the server clock.
- Authentication on the field.

## Open questions

None.

## Questions asked

- Q1: Name and type? Answer: field `serverTime` of type `String!`, resolved by `def server_time(self) -> str` in `Query` next to `health`. Accepted with `yes`.
- Q2: Format of the string? Answer: `datetime.now(UTC).isoformat()`, with the `+00:00` suffix. Accepted with `yes`.
- Q3: How is a value that changes each call tested? Answer: a range test, `before <= parsed <= after`, with no clock seam. Accepted with `yes`.
- Q4: What is not included and what is the file scope? Answer: the five items under Out of scope. The scope is `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_server_time.py`. Accepted with `yes`.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. The `ARCHITECTURE.md` boundary that a resolver holds no business logic is met, because the resolver reads the clock only.
