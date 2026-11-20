# graphql-server-year

> [!SUCCESS] Agreed
> Created `2026-11-16` · Updated `2026-11-16` · Kind `feature` · Risk ``

## What the client asked for

Thêm một field GraphQL serverYear vào backend, trả về năm UTC hiện tại dạng số nguyên, có test.

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `serverYear` of type `Int!`, resolved by `def server_year(self) -> int` after `server_weekday`. It returns `datetime.now(UTC).year`, a four-digit year that fits the 32-bit GraphQL `Int`. The resolver reads nothing from the database and calls no service, so it answers while Postgres is down. The frontend does not use it in this task. The tests live in a new file `apps/backend/tests/test_server_year.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ serverYear }` returns HTTP 200 with no `errors`, and `data.serverYear` is an integer, not a string or a boolean.
- [ ] `data.serverYear` is the year of the UTC date read before the request or of the UTC date read after it.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverYear` and no `errors`.
- [ ] The query `{ serverYear { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`, `test_server_weekday.py`) still pass.

## Out of scope

- Any use of `serverYear` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the new field yet.
- A REST endpoint for the year.
- A time zone other than UTC.
- A change to `serverTime`, `serverDate`, or `serverWeekday`.
- Authentication on the field.

## Open questions

None.

## Questions asked

- Q1: Name and type? Answer: field `serverYear` of type `Int!`, resolved by `def server_year(self) -> int` in `Query` after `server_weekday`, with no string. Accepted with `yes`, relayed by the coordinator.
- Q2: Source of the value? Answer: `datetime.now(UTC).year`, with no database read and no service call. Accepted with `yes`, relayed by the coordinator.
- Q3: How is a value that changes with time tested? Answer: four tests with no clock seam. The value is an integer, it lies between the years of two UTC readings around the request, it is returned when the database refuses connections, and a sub-selection gives `BAD_REQUEST`. Accepted with `yes`, relayed by the coordinator.
- Q4: What is not included and what is the file scope? Answer: the five items under Out of scope. The scope is `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_server_year.py`. Accepted with `yes`, relayed by the coordinator.
- Q5: Which branch? Answer: the current branch `test/review-builtins-run`, with no new branch. Accepted with `yes`, relayed by the coordinator.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. The `ARCHITECTURE.md` boundary that a resolver holds no business logic is met, because the resolver reads the clock only.
