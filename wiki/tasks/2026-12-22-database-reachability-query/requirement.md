# database-reachability-query

> [!SUCCESS] Agreed
> Created `2026-12-22` · Updated `2026-12-22` · Kind `observability`

<!-- `baozi task-advance` writes the status line from state.yml, Agreed once the
     client has confirmed the acceptance criteria. Never edit that line. Set
     Updated whenever this file changes. -->

## What the client asked for

"SL1 of wiki/specs/health-status.md" (slice SL1: Database reachability query)

## What this actually means

The project owner cannot tell a dead database from a dead backend on a running deployment without reading logs. The owner, and later the app's footer, needs to ask the running backend whether its database answers, without signing in. It is needed now because the first deployment is coming.

```mermaid
flowchart LR
  A[Ask the running backend, no sign-in] --> B{Database answers within 10 seconds?}
  B -->|yes| C[Reply: reachable]
  B -->|no, for any reason| D[Reply: not reachable, one warning log line]
```

## Affected users and systems

- Project owner: asks by hand
- Backend API: gains the answer
- Database: read only
- Footer status line (slice SL2): later consumer, not built here

## Constraints

- C1: GraphQL only, and the field is public, an exception to the rule that new fields need a token
- C2: `DATABASE_URL`, `OPENAI_API_KEY`, and tokens never appear in a log line or a response
- C3: Nothing is written to the database
- C4: The existing `health` field and the Render and Docker Compose health checks do not change

## Acceptance criteria

- [ ] AC1: With the database running, `databaseReachable` sent without a token returns `true`
- [ ] AC2: With the database stopped, hung, or refusing the password, `databaseReachable` returns `false` within 10 seconds with no `errors`, and `health` still returns `ok`
- [ ] AC3: With a wrong token, `databaseReachable` still returns its result
- [ ] AC4: A misspelled field name returns `errors`
- [ ] AC5: With the database running, 20 concurrent queries all return `true`
- [ ] AC10: Each check that returns `false` writes one warning log line naming the exception class, with no exception message, connection string, or password

A missing connection setting, no free connection, or any other failure inside the check also returns `false`. The 10 second limit holds for each request, including concurrent ones.

## Out of scope

- The footer status line (slice SL2)
- Checking OpenAI, Nominatim, or Supabase Auth
- Uptime history, alerts, or a status page
- Rate limiting
- Changing the health check of Render or Docker Compose

## Areas of concern

None: no recorded rule conflicts with the request.

## Open questions

## Questions asked

- Who needs this and why? The project owner, to tell a dead database from a dead backend without reading logs (source: `wiki/specs/health-status.md`)
- Which question do the signals answer, and who reads it? "Does the database answer?", read by the project owner by hand and later by the footer, with no alert (source: the spec)
- What is done, and what is not included? The spec's AC1 to AC5 and its Out of scope (source: the spec)
- Why now? The first deployment to Render and Vercel is coming, and the running database needs a check
- Should a failed check be logged? Yes, one warning line with the exception class and no message, as AC10
- Is there a deadline or constraint that changes the approach? No

## Recorded rules checked

None: the project has no `wiki/domain/` page.

## Related

- [health-status spec](../../specs/health-status.md)
