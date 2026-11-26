# graphql-server-month

> [!SUCCESS] Agreed
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk ``

## What the client asked for

add a serverMonth GraphQL field returning the current UTC month

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `serverMonth` of type `String!`, resolved by `def server_month(self) -> str` after `server_weekday`. It returns the English name of the current UTC month, one of `January`, `February`, `March`, `April`, `May`, `June`, `July`, `August`, `September`, `October`, `November`, `December`. The name comes from a module constant tuple `MONTH_NAMES` of the twelve names indexed by `datetime.now(UTC).month - 1`, so the value does not depend on the host locale, which `strftime("%B")` and `calendar.month_name` do. The resolver reads nothing from the database and calls no service, so it answers while Postgres is down. The frontend does not use it in this task. The tests live in a new file `apps/backend/tests/test_server_month.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ serverMonth }` returns HTTP 200 with no `errors`, and `data.serverMonth` is one of the twelve names `January` to `December`.
- [ ] `data.serverMonth` is the month name of the UTC date read before the request or of the UTC date read after it.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverMonth` and no `errors`.
- [ ] The query `{ serverMonth { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`, `test_server_weekday.py`) still pass.

## Out of scope

- Any use of `serverMonth` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the new field yet.
- A REST endpoint for the month.
- A time zone other than UTC.
- A change to `serverTime`, `serverDate`, or `serverWeekday`.
- Authentication on the field.
- A GraphQL enum type for the month, and a numeric month.

## Open questions

None.

## Questions asked

- Q1: Who asked, and what problem does it solve? Answer: the project owner, who adds one more UTC clock field to the GraphQL API after `serverTime`, `serverDate`, and `serverWeekday`. No deadline or outside constraint changes the approach.
- Q2: Name, type, and value format? Answer: field `serverMonth` of type `String!`, resolved by `def server_month(self) -> str` in `Query` after `server_weekday`, returning the full English name with a capital first letter, exactly the twelve values `January` to `December`, with no enum and no number.
- Q3: How is English guaranteed? Answer: a constant tuple `MONTH_NAMES` of the twelve names indexed by `datetime.now(UTC).month - 1`, with no `strftime` and no `calendar`.
- Q4: How is a value that changes with time tested? Answer: four tests with no clock seam. The value is in the twelve names, it equals the name of the UTC date before or after the request, it is returned when the database refuses connections, and a sub-selection gives `BAD_REQUEST`.
- Q5: What is not included and what is the file scope? Answer: the six items under Out of scope. The scope is `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_server_month.py`.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. `ARCHITECTURE.md` is empty, so no recorded boundary applies. The resolver reads the clock only and holds no business logic.
