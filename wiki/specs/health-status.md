# health-status

> [!SUCCESS] Built
> Created `2026-12-22` · Updated `2026-12-22`

<!-- The contract of one feature, written before its code exists.
     `baozi spec-status` writes the status line: Approved once the user
     agrees, Draft when the spec reopens. Built marks a spec whose slices have
     all shipped. Set Updated whenever this file changes.
     Keep every heading, bold label, id, and table header in English, since
     `baozi spec-gate` reads them, and write the content in the project's
     language.
     The tasks of the slices cite every id below, UC, E, AC, S, EP, and SL, so
     an id keeps its number. To drop one, keep its id and write `Retired:` and
     the reason where its text was, such as `- E3: Retired: the lock moved to
     the identity provider`. New work takes the next free number. -->

<!-- -->

> [!SUMMARY]
> Anyone who opens the app sees in the footer whether the database is reachable, and can tell a database outage from a backend outage. The project owner can ask the backend the same thing without signing in.

## Actors

- App visitor: wants to see whether the app's database is working, signed in or not
- Project owner: wants to tell a dead database from a dead backend on a running deployment without reading logs

## Use cases

### UC1: See the database status in the footer

- **Actor and trigger:** an app visitor opens any page.
- **Happy path:**
  1. The visitor opens a page, and the footer shows "Đang kiểm tra…".
  2. The check succeeds, and the footer shows "Cơ sở dữ liệu: hoạt động".
  3. While the page is open and visible, the status is checked again every 60 seconds. The last result stays on screen until the new one arrives, so "Đang kiểm tra…" shows only before the first result.
- **Edge cases:**
  - E1: the database check fails for any reason → the footer shows "Cơ sở dữ liệu: mất kết nối"
  - E2: the backend is down, does not answer within 10 seconds, or replies with an error → the footer shows "Không liên lạc được máy chủ" after one attempt with no retry, and the rest of the page is not affected
  - E3: the status changes while the page is open, including recovery → the footer updates at the next check without a reload
  - E4: the visitor is not signed in, or later holds an expired token once sign-in exists → the status shows as usual. The app has no sign-in today, and this feature does not wait for it

### UC2: Ask the backend whether the database is reachable

- **Actor and trigger:** the project owner wants to check a running backend.
- **Happy path:**
  1. The owner sends the `databaseReachable` query without a token.
  2. The backend replies `true`.
- **Edge cases:**
  - E5: the database check fails for any reason, such as a stopped or hung database, a wrong password, a missing connection setting, or no free connection → the reply is `false` within 10 seconds, with no `errors`
  - E6: a wrong token is sent → the reply is still `true` or `false`
  - E7: the query is invalid, such as a misspelled field → the reply holds GraphQL `errors`, as today
  - E8: many requests arrive at once → each gets its own result, and nothing is written to the database

## Acceptance criteria

- [ ] AC1: With the database running, `databaseReachable` sent without a token returns `true` · UC2
- [ ] AC2: With the database stopped, hung, or refusing the password, `databaseReachable` returns `false` within 10 seconds with no `errors`, and `health` still returns `ok` · E5
- [ ] AC3: With a wrong token, `databaseReachable` still returns its result · E6
- [ ] AC4: A misspelled field name returns `errors` · E7
- [ ] AC5: With the database running, 20 concurrent queries all return `true` · E8
- [ ] AC6: Every page, without signing in, shows "Đang kiểm tra…" and then "Cơ sở dữ liệu: hoạt động" in the footer · UC1, E4
- [ ] AC7: With the database stopped, the footer shows "Cơ sở dữ liệu: mất kết nối" · E1
- [ ] AC8: With the backend stopped, slower than 10 seconds, or replying with an error, the footer shows "Không liên lạc được máy chủ" and the page stays usable · E2
- [ ] AC9: In an open, visible tab, the footer follows the database being stopped or started again within 70 seconds · E3
- [ ] AC10: Each check that returns `false` writes one warning log line naming the exception class, with no exception message, connection string, or password · E5
- [ ] AC11: On return to a tab hidden for more than 60 seconds, a new check starts at once and its result, including "Không liên lạc được máy chủ", shows within 15 seconds without a reload · UC1
- [ ] AC12: A screen reader announces a changed status without interrupting, and stays silent when a check returns the same status · UC1

## Frontend

| Id | Screen | How a user gets to it | States | Calls |
| --- | --- | --- | --- | --- |
| S1 | Footer status line | It is on every page, except the Next.js global error page, which replaces the root layout | loading: "Đang kiểm tra…"; normal: "Cơ sở dữ liệu: hoạt động"; database down: "Cơ sở dữ liệu: mất kết nối"; error: "Không liên lạc được máy chủ"; empty: none, since a check always has a result or an error | EP1 |

## Backend API

- Conventions: GraphQL only. A public field needs no token and is an exception to the rule that new fields need one. Errors use GraphQL `errors` with `extensions.code`. No pagination.

### EP1: POST /graphql

- **Does:** the query field `databaseReachable` says whether the database answers, for UC1 and UC2. The existing `health` field does not change. The router also answers the same query over GET and WebSocket; the footer uses POST.
- **Who may call it:** anyone, with or without a token.
- **Safe to retry:** yes, it only reads.
- **Side effects:** None

| Request field | Type | Required | Rule |
| --- | --- | --- | --- |
| None | none | no | The field takes no argument |

| Response field | Type | Notes |
| --- | --- | --- |
| databaseReachable | Boolean! | `false` when the database check fails for any reason |

| Errors: status | Code | When |
| --- | --- | --- |
| 200 | BAD_REQUEST | The query has a syntax or validation error |
| 400 | None, plain text | The request holds no runnable query: no query, an unknown operationName, a body that is not JSON, or a wrong content type |
| 200 | INTERNAL_ERROR | An unexpected failure outside the database check |

## Data

None: the feature only checks that the database answers and stores nothing.

## Out of scope

- Checking OpenAI, Nominatim, or Supabase Auth
- Uptime history, alerts, or a separate status page
- Changing the health check of Render or Docker Compose
- Rate limiting, although anyone can call the field and each call reaches the database

## Open questions

## Slices

| Id | Slice | Covers | After | Task |
| --- | --- | --- | --- | --- |
| SL1 | Database reachability query | EP1, AC1, AC2, AC3, AC4, AC5, AC10 | | 2026-12-22-database-reachability-query |
| SL2 | Footer status line | S1, AC6, AC7, AC8, AC9, AC11, AC12 | SL1 | 2026-12-22-database-status-footer |

## Related

- [Use GraphQL](../decisions/2026-11-03-use-graphql.md)
- [Architecture](../ARCHITECTURE.md)
