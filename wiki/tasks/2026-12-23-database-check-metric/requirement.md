# database-check-metric

> [!SUCCESS] Agreed
> Created `2026-12-23` · Updated `2026-12-23` · Kind `observability`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"SL1 of wiki/specs/database-check-metric.md . The base branch is dev."

## What this actually means

The project owner cannot tell whether the database dropped unless someone was watching the footer or reads the log. The owner needs to ask the running backend, without signing in, how many database checks have failed and since when it has been counting. Each failure can also be found in the backend's log, which covers the time before a restart. No check runs on its own, so the count covers only the moments when someone had a page open and visible, or sent the query.

```mermaid
flowchart LR
  A[Owner asks the running backend, no sign-in] --> B[Reply: failed checks, and counting since when]
  B --> C{Count above 0?}
  C -->|yes| D[Search the log for the class of each failure]
  C -->|no| E[No check failed since then, or no check ran]
  E -->|started moments ago| D
```

## Affected users and systems

- Project owner: asks by hand, and reads the log
- App visitor: sees no change; an open, visible page runs the checks that are counted
- Backend API: gains the answer
- Backend log: keeps its existing line per failed check
- Database: not contacted by the new answer
- Docs: `docs/technical-design.md` and `docs/deploy.md`

## Constraints

- C1: GraphQL only, and the new field is public
- C2: `databaseReachable` keeps its result, its 8 second limit, and its log line
- C3: Nothing this change adds puts an exception message, connection string, password, or token in a log line or a response
- C4: The count and its start time live only in the memory of the backend process, and nothing is written to the database
- C5: The footer and every other screen stay as they are
- C6: The work starts from `dev`, and its pull request goes into `dev`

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

In AC1, "launch" is the start of the Uvicorn process, not of the container. In AC8, the count returned in the same request may or may not include that request's own checks.

In AC10, the waiting check adds 1. Checks that hold the slots and also fail add their own. In AC11, a test may cancel the check directly.

AC12 covers the schema block, the text on public fields, and the token rule in the error table.

## Out of scope

- Alerts, a dashboard, and any screen that shows the count
- Storing the count, or keeping it across a restart
- Running checks on a schedule
- Counting outages: one outage raises the count once per failed check
- Failures of other queries, and of the migration before the backend starts
- The number of successful checks, and the time or class of a failure in the reply
- A second log line, a new log format, or a log level or time added by the backend
- Rate limiting, although a caller can raise the count while the database is down or slow
- Adding up counts across processes, including two that overlap during a deploy

## Areas of concern

- K1: `docs/technical-design.md` requires a token on every new field, except `databaseReachable` and `dish` · Owner: project owner · Resolved: the approved spec makes this field one more public exception, and AC12 records it

## Open questions

## Questions asked

- Who needs this and why? The project owner, to know whether the database drops between deploys (source: `wiki/specs/database-check-metric.md`)
- Which question do the signals answer, and who reads it? How many checks have failed, since when, and the class of each failure. The project owner reads it by hand, from the query and the log, with no alert (source: the spec)
- What is done, and what is not included? The spec's AC1 to AC13 and its Out of scope (source: the spec)
- Why now? The backend already runs on Render, and today a drop shows only when someone is watching the footer or reads the log
- Is there a deadline or constraint that changes the approach? No

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [database-check-metric spec](../../specs/database-check-metric.md)
- [Use GraphQL](../../decisions/2026-11-03-use-graphql.md)
