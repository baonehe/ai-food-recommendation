# Review brief of server-quarter

> [!NOTE] Draft
> Created `2026-11-26` · Updated `2026-11-26` · Round `1`

## What this PR does

The GraphQL `Query` type gains a `serverQuarter` field of type `Int!` that returns the quarter of the current UTC date, computed on each request as `(month - 1) // 3 + 1`.

```mermaid
flowchart LR
    C[Client posts query serverQuarter] --> G[POST /graphql]
    G --> R[Query.server_quarter]
    R --> N[datetime.now UTC month]
    N --> Q[month minus 1, floor divide by 3, plus 1]
    Q --> O[data.serverQuarter is 1 to 4]
    G -->|sub-selection on an Int| E[error with extensions.code BAD_REQUEST, data null]
```

## Techniques

### Integer floor division to bucket months

Floor division `//` divides and drops the remainder, so consecutive integers fall into equal-sized buckets. Subtracting 1 first makes the months zero-based, so each bucket starts on a quarter boundary.

The resolver in `apps/backend/app/graphql/schema.py` maps months 1 to 3 to 0, months 4 to 6 to 1, months 7 to 9 to 2, and months 10 to 12 to 3, then adds 1. No month gives a value outside 1 to 4.

### Strawberry field naming

Strawberry turns a snake_case method under `@strawberry.field` into a camelCase GraphQL field and reads the return annotation as the field type. Here `server_quarter(self) -> int` becomes `serverQuarter: Int!`, the same way `server_year` and `server_month` became `serverYear` and `serverMonth`.

## Business flow

A client can now ask the server which quarter of the year it is in UTC, in the same query as the other server date fields.

```mermaid
flowchart LR
    subgraph Before
        B1[Client] --> B2[serverYear, serverMonth, serverWeekday]
        B2 --> B3[Client computes the quarter itself]
    end
    subgraph After
        A1[Client] --> A2[serverQuarter]
        A2 --> A3[Integer 1 to 4 from the server clock]
    end
```

## Trade-offs

- The value comes from the server clock, so a server whose clock is wrong returns the wrong quarter, and the `TestClient` tests cannot catch that.
- A request served across a quarter boundary may return either quarter. The test accepts the value read before or after the request.
- The test helper `utc_quarter()` repeats the resolver's formula, so the expected-value test cannot catch a mistake made in both places.

## Developer decisions

- Round 1: put the arithmetic in the resolver beside `server_year` and `server_month`, the plan's Option A, instead of a new module in `app/services/`.
- Round 1: mirror `test_server_weekday.py` for the client fixture, the unreachable database fixture, and the sub-selection error test.
- Round 1: leave the frontend and the generated types in `apps/frontend/src/gql/` unchanged, as the requirement's Out of scope says.

## What to learn

- **Where it fits.** A small derived value that every caller computes the same way, read from one clock on every request.
- **Where it stops.** A time zone other than UTC, or a fiscal year that starts in another month, needs a parameter and its own tests.
- **To practise.** Test a date-derived value at fixed boundary dates, such as the last day of March and the first day of April, instead of recomputing it with the same formula.

Keywords: `floor division` · `strawberry field` · `UTC clock`

## Related

None
