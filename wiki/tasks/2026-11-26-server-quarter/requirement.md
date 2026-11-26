# Server quarter

> [!SUCCESS] Agreed
> Created `2026-11-26` · Updated `2026-11-26` · Kind `feature` · Risk `low`

## What the client asked for

Add a GraphQL field that tells which quarter of the year it is on the server.

## What this actually means

The GraphQL API gains a query field `serverQuarter` that returns the current quarter of the UTC date as a whole number from 1 to 4, read when the request is served, the way `serverWeekday` and `serverMonth` already work.

## Acceptance criteria

- [ ] `{ serverQuarter }` returns 200 with no `errors`, and `data.serverQuarter` is an integer from 1 to 4.
- [ ] The value equals `(month - 1) // 3 + 1` for the UTC date read just before or just after the request.
- [ ] The field still answers when the database refuses connections.
- [ ] `{ serverQuarter { x } }` fails with one error whose `extensions.code` is `BAD_REQUEST`, and `data` is null.

## Out of scope

- The frontend, and the generated types in `apps/frontend/src/gql/`.
- Time zones other than UTC.

## Open questions

None.

## Questions asked

- Which time zone decides the quarter? UTC, like the other server date fields.
- Number or name? A whole number from 1 to 4.

## Recorded rules checked

None: the testbed records no domain page.

## Related

None
