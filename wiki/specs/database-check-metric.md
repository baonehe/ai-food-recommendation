# database-check-metric

> [!SUCCESS] Built
> Created `2026-12-23` · Updated `2026-12-23`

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
> The project owner can ask the running backend how many database checks have failed since its process started, as a sign of whether the database drops between deploys. Each failure also leaves one line in the backend's log, which covers the time before a restart.

## Actors

- Project owner: wants to know whether the database drops between deploys, without watching the footer
- App visitor: takes part without knowing it, because the footer of an open page runs the database checks that are counted

## Use cases

A database check is one run of the existing `databaseReachable` field. A request that asks for the field under several aliases runs one check per alias. A check fails when the field returns `false`. No check runs on its own, so the count covers only the moments when someone had a page open or sent the query.

### UC1: Read how many checks failed

- **Actor and trigger:** the project owner wants to know whether the database dropped while the current backend process was running.
- **Happy path:**
  1. The owner sends the `databaseCheckFailures` query without a token.
  2. The backend replies with the number of failed checks and the time it started counting from 0. Counting starts while the backend process starts, before it accepts a request.
  3. A count above 0 tells the owner that checks failed since that time. A wrong password or a missing connection setting counts too, and the log of UC2 names the class of each failure.
- **Edge cases:**
  - E1: no check has failed since the process started, or no check has run → the count is 0. The reply does not tell the two apart
  - E2: the backend process restarted, after a deploy, a crash, or Render stopping the idle service → the count starts again from 0, and the start time is the new one. The owner's own query may wake an idle backend, and it then returns 0 with a start time of moments ago. Earlier failures are only in the log
  - E3: the database is down when the owner asks → the reply comes as usual, because the field never contacts the database
  - E4: the token is missing, expired, or wrong → the reply is the same
  - E5: the query is invalid, such as a misspelled field → the reply holds GraphQL `errors`, as today
  - E6: several checks fail at the same time → each one is counted once
  - E7: one request asks for `databaseReachable` and the count together → the count may or may not include that request's own checks, and the next request's count includes them

### UC2: Find each failure in the log

- **Actor and trigger:** the project owner saw a count above 0, or wants the failures from before a restart.
- **Happy path:**
  1. The owner opens the backend's log and searches for `database.unreachable`.
  2. The log shows one line per failed check, `database.unreachable error_class=<Class>`, which names the kind of failure. The backend writes this line today, and its format does not change. The line itself holds no time, so any time shown comes from the log viewer.
- **Edge cases:**
  - E8: a check waits its full 8 seconds behind other checks, so it fails although the database may be up → it is counted and logged with the class `TimeoutError`, because `databaseReachable` returned `false`. A hung database can give the same class, so neither the count nor the log tells the two apart
  - E9: a check is cancelled before it has a result → it is neither counted nor logged. A check that finishes while the backend shuts down counts like any other
  - E10: the failure's message holds the connection string or the password → the line holds only the class name
  - E11: the reader has no access to the backend's log → they have only the count of UC1, which gives no time or class for a failure
  - E12: the host no longer keeps the log of that time → the failure cannot be found. The project has not recorded how long Render keeps a log

## Acceptance criteria

- [ ] AC1: On a backend process that has run no check, `databaseCheckFailures { count since }` sent without a token returns `count` 0 and a `since` in ISO 8601 with the UTC offset, no earlier than the launch of the process and no later than the first request it accepts · UC1, E1
- [ ] AC2: With the database stopped, three `databaseReachable` queries raise `count` by exactly 3. A check that returns `true` leaves it unchanged, and `since` stays the same throughout · UC1
- [ ] AC3: After failures and a restart of the backend process, `count` is 0 and `since` is later than before · E2
- [ ] AC4: With the database stopped, `databaseCheckFailures` replies with no `errors`, opens no database connection, and leaves `count` unchanged · E3
- [ ] AC5: With a wrong token, `databaseCheckFailures` returns the same result as without one · E4
- [ ] AC6: A misspelled field inside `databaseCheckFailures` returns `errors` with the code `BAD_REQUEST` · E5
- [ ] AC7: 20 checks that fail at the same time raise `count` by exactly 20 · E6
- [ ] AC8: One request that holds both `databaseReachable` and `databaseCheckFailures` while the database is stopped returns both with no `errors`, and the next request's count includes that failure. Three aliases of the reachability field in one request raise the count by 3 · E7
- [ ] AC9: Each failed check writes exactly one warning line `database.unreachable error_class=<Class>`, with no exception message, connection string, or password, so the number of new lines equals the rise in `count` · UC2, E10
- [ ] AC10: A check that waits its full 8 seconds behind other checks raises `count` by 1 and writes one line with the class `TimeoutError` · E8
- [ ] AC11: A cancelled check leaves `count` unchanged and writes no `database.unreachable` line · E9
- [ ] AC12: `docs/technical-design.md` lists the new field and names it as an exception to the rule that every new field needs a token · UC1, E4
- [ ] AC13: `docs/deploy.md` shows the query, says that a restart resets the count, including when Render stops the idle service, and says to search the log for `database.unreachable` to find earlier failures · UC2, E2, E11, E12

## Frontend

None: the feature is backend only. The project owner sends the query directly, and the footer does not change.

## Backend API

- Conventions: GraphQL only. Errors use GraphQL `errors` with `extensions.code`. No pagination. `docs/technical-design.md` requires a token on every new field, and this one is a public exception, like `databaseReachable`.

### EP1: POST /graphql

- **Does:** the new query field `databaseCheckFailures: DatabaseCheckFailures!` returns how many database checks have failed since the backend process started, for UC1. `databaseReachable` keeps its result and its time limit.
- **Who may call it:** anyone, with or without a token.
- **Safe to retry:** yes, it only reads, and reading does not reset the count.
- **Side effects:** None

| Request field | Type | Required | Rule |
| --- | --- | --- | --- |
| None | none | no | The field takes no argument |

| Response field | Type | Notes |
| --- | --- | --- |
| databaseCheckFailures.count | Int! | Failed checks since `since`, 0 or more |
| databaseCheckFailures.since | String! | When this backend process started counting from 0, in ISO 8601 with the UTC offset, like `serverTime` |

| Errors: status | Code | When |
| --- | --- | --- |
| 200 | BAD_REQUEST | The query has a syntax or validation error |
| 400 | None, plain text | The request holds no runnable query, as for every field today |
| 200 | INTERNAL_ERROR | An unexpected failure, with its message masked |

## Data

None: the count and its start time live in the memory of the one backend process, and a restart loses them.

## Out of scope

- Alerts, a dashboard, and any screen that shows the count
- Storing the count, or keeping it across a restart
- Running checks on a schedule, so a drop while nobody has a page open is not seen
- Counting outages. One outage raises the count once per failed check, so the count grows with the number of open pages
- Failures of other queries, such as `dish` or `appInfo` returning `DATABASE_UNAVAILABLE`, and of the migration that runs before the backend starts
- The number of successful checks, and the time or class of a failure in the reply. The log holds the class
- A second log line, a new log format, or a log level and time added by the backend. Structured logs for the whole backend stay in milestone M8
- Stopping a caller from raising the count by sending many checks while the database is down or slow, since `databaseReachable` is already public with no rate limit
- Adding up counts across several backend processes, since the project runs one

## Open questions

## Slices

| Id | Slice | Covers | After | Task |
| --- | --- | --- | --- | --- |
| SL1 | Failure count of the database check | EP1, AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13 | | 2026-12-23-database-check-metric |

## Related

- [health-status](health-status.md)
- [Use GraphQL](../decisions/2026-11-03-use-graphql.md)
- [Architecture](../ARCHITECTURE.md)
