# graphql-server-weekday

> [!SUCCESS] Agreed
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk ``

## What the client asked for

Thêm một field GraphQL serverWeekday vào backend, trả về thứ trong tuần theo UTC bằng tiếng Anh (Monday đến Sunday), có test.

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `serverWeekday` of type `String!`, resolved by `def server_weekday(self) -> str` after `server_date`. It returns the English name of the current UTC weekday, one of `Monday`, `Tuesday`, `Wednesday`, `Thursday`, `Friday`, `Saturday`, `Sunday`. The name comes from a constant tuple of the seven names indexed by `datetime.now(UTC).weekday()`, so the value does not depend on the host locale, which `strftime("%A")` and `calendar.day_name` do. The resolver reads nothing from the database and calls no service, so it answers while Postgres is down. The frontend does not use it in this task. The tests live in a new file `apps/backend/tests/test_server_weekday.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ serverWeekday }` returns HTTP 200 with no `errors`, and `data.serverWeekday` is one of `Monday`, `Tuesday`, `Wednesday`, `Thursday`, `Friday`, `Saturday`, `Sunday`.
- [ ] `data.serverWeekday` is the weekday name of the UTC date read before the request or of the UTC date read after it.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverWeekday` and no `errors`.
- [ ] The query `{ serverWeekday { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`) still pass.

## Out of scope

- Any use of `serverWeekday` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the new field yet.
- A REST endpoint for the weekday.
- A time zone other than UTC.
- A change to `serverTime` or `serverDate`.
- Authentication on the field.
- A GraphQL enum type for the weekday.

## Open questions

None.

## Questions asked

- Q1: Name and type? Answer: field `serverWeekday` of type `String!`, resolved by `def server_weekday(self) -> str` in `Query` after `server_date`, with no enum. Accepted with `yes`, relayed by the coordinator.
- Q2: Value format? Answer: the full English name with a capital first letter, exactly the seven values `Monday` to `Sunday`. Accepted with `yes`, relayed by the coordinator.
- Q3: How is English guaranteed? Answer: a constant tuple of the seven names indexed by `datetime.now(UTC).weekday()`, with no `strftime`. Accepted with `yes`, relayed by the coordinator.
- Q4: How is a value that changes with time tested? Answer: four tests with no clock seam. The value is in the seven names, it equals the name of the UTC date before or after the request, it is returned when the database refuses connections, and a sub-selection gives `BAD_REQUEST`. Accepted with `yes`, relayed by the coordinator.
- Q5: What is not included and what is the file scope? Answer: the six items under Out of scope. The scope is `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_server_weekday.py`. Accepted with `yes`, relayed by the coordinator.
- Q6: Which branch? Answer: the current branch `test/real-cases-2026-11-13-r3`, with no new branch. Accepted with `yes`, relayed by the coordinator.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. The `ARCHITECTURE.md` boundary that a resolver holds no business logic is met, because the resolver reads the clock only.
