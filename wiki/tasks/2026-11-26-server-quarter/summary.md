# Summary of server-quarter

> [!NOTE] Draft
> Created `2026-11-26` · Updated `2026-11-26` · Kind `feature` · Risk `low`

## What changed

The GraphQL `Query` type has a new `serverQuarter: Int!` field. Its resolver in `apps/backend/app/graphql/schema.py` returns `(datetime.now(UTC).month - 1) // 3 + 1`, next to `server_year` and `server_month`, and reads no database. `apps/backend/tests/test_server_quarter.py` covers the four acceptance criteria through the `/graphql` endpoint, with the same fixtures as `test_server_weekday.py`.

## Why

A client asked for a GraphQL field that tells which quarter of the year it is on the server. Without it, a caller has to derive the quarter from `serverMonth` itself.

## Acceptance criteria

- [x] `{ serverQuarter }` returns 200 with no `errors`, and `data.serverQuarter` is an integer from 1 to 4. · Evidence: `test_server_quarter_is_an_integer_from_one_to_four` passed
- [x] The value equals `(month - 1) // 3 + 1` for the UTC date read just before or just after the request. · Evidence: `test_server_quarter_is_the_quarter_of_a_utc_date_read_around_the_request` passed
- [x] The field still answers when the database refuses connections. · Evidence: `test_server_quarter_returns_when_the_database_refuses_connections` passed
- [x] `{ serverQuarter { x } }` fails with one error whose `extensions.code` is `BAD_REQUEST`, and `data` is null. · Evidence: `test_server_quarter_with_a_sub_selection_reports_bad_request` passed

## Tests

`docker compose exec -T backend uv run pytest`: 67 passed. The tests do not check the deployed server's clock, and the expected-value test computes the quarter with the same formula as the resolver.

## Evidence

None recorded.

## Decisions made without asking

- The sub-selection test passed before the resolver existed, because an unknown field also returns `BAD_REQUEST`. It stays as a guard that `serverQuarter` remains a scalar. Undo by deleting `test_server_quarter_with_a_sub_selection_reports_bad_request`.
- The range test checks `type(quarter) is int`, so a boolean or a float fails it. Undo by dropping that assert.

## Wiki updates

none. The wiki records no API pages, so no page describes the GraphQL fields this change extends.

## Rollback

Two-way. A revert of the commit removes the field.

## Deployment

None.

## Open items

- Test Result: `apps/backend/tests/test_server_quarter.py:15`, `utc_quarter()` repeats the resolver's formula, so a formula wrong in both places still passes. Checking fixed dates such as 2026-03-31 and 2026-04-01 would catch it.
- Test Result: `apps/backend/tests/test_server_quarter.py:51` reads `data.serverQuarter` before checking for no `errors`, so a resolver error shows as a `TypeError`.

## Related

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
