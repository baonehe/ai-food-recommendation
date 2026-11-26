# graphql-server-date

> [!SUCCESS] Agreed
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk ``

## What the client asked for

Thêm một field GraphQL serverDate vào backend, trả về ngày UTC hiện tại dạng YYYY-MM-DD, có test.

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `serverDate` of type `String!`, resolved by `def server_date(self) -> str` next to `health`. It returns `datetime.now(UTC).date().isoformat()`, such as `2026-11-13`, the date in UTC and not in the server's local zone. The resolver reads nothing from the database and calls no service, so it answers while Postgres is down. The frontend does not use it in this task. The tests live in a new file `apps/backend/tests/test_server_date.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ serverDate }` returns HTTP 200 and `data.serverDate` is a string that matches `^\d{4}-\d{2}-\d{2}$` and that `date.fromisoformat` parses.
- [ ] The parsed date lies between two readings of `datetime.now(UTC).date()` taken before and after the request.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverDate` and no `errors`.
- [ ] The query `{ serverDate { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`) still pass.

## Out of scope

- Any use of `serverDate` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the new field yet.
- A REST endpoint for the date.
- A time zone other than UTC.
- A `serverTime` field, which another task covers.
- Authentication on the field.

## Open questions

None.

## Questions asked

- Q13: Which branch? Answer: the current branch `test/real-cases-2026-11-13-r2`, with no new branch. Accepted with `yes`.
- Q14: Name and type? Answer: field `serverDate` of type `String!`, resolved by `def server_date(self) -> str` in `Query` after `health`. Accepted with `yes`.
- Q15: Format and zone? Answer: `datetime.now(UTC).date().isoformat()`, the UTC date as `YYYY-MM-DD`. The test checks a regex and `date.fromisoformat`. Accepted with `yes`.
- Q16: How is a value that changes with time tested? Answer: a range test, `before <= parsed <= after`, with no clock seam. Accepted with `yes`.
- Q17: What is not included and what is the file scope? Answer: the five items under Out of scope. The scope is `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_server_date.py`. Accepted with `yes`.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. The `ARCHITECTURE.md` boundary that a resolver holds no business logic is met, because the resolver reads the clock only.
