# Review brief of database-reachability-query

> [!NOTE] Draft
> Created `2026-12-22` · Updated `2026-12-22` · Round `3`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

It adds a public GraphQL field, `databaseReachable`, that answers `true` when Postgres runs `select 1` for the backend within 8 seconds, and `false` otherwise.

```mermaid
flowchart TD
  A[POST /graphql databaseReachable, no token] --> B{One of 4 slots free in time?}
  B -->|no| F[Log one warning with the exception class]
  B -->|yes| C[Open a new psycopg connection and run select 1]
  C --> D{Finished before the 8 second deadline?}
  D -->|yes, no error| T[Reply true]
  D -->|error| F
  D -->|no| E[Shut the socket or cancel the task]
  E --> F
  F --> G[Reply false, no errors entry]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- (!) Can it answer `false` while the database is fine? → Yes, under load · the 8 seconds include the wait for one of the 4 slots, and the field has no rate limit, so queued calls can run out of time.
- Can a flood of calls make the app hold unlimited database connections? → No · `MAX_CHECKS = 4` caps the checks running on one event loop, and the Dockerfile starts one uvicorn process, although each call still opens and closes its own connection.
- Can the reply or the log leak the password or the database address? → No · the reply is a boolean, the log line holds only `type(error).__name__`, and the tests look for the password and `127.0.0.1` in the captured log.
- Does it change what Render or Docker Compose use to check health? → No · the `health` resolver, `render.yaml`, and `docker-compose.yml` are not in the diff.
- (!) Can a stalled `select 1` stay on the database server? → Possibly · shutting the socket sends no cancel, and the check's connection does not take the `statement_timeout` that `db.py` sets, which is an open suggestion in `review.md`.
- (!) Has it run against Supabase, Render, or over TLS? → No · the tests use the Compose Postgres and a local proxy with `sslmode=disable`.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Ending a stuck read by shutting its socket

A timeout on waiting only stops the caller from waiting. The work behind it can go on and keep holding a connection. Shutting down the network socket ends the read itself, so the task that was blocked on it finishes with an error.

`database.disconnect` duplicates the connection's file descriptor with `os.dup` and calls `shutdown(SHUT_RDWR)` on the duplicate when `run_check` passes its deadline. If that raises `OSError`, it calls `pgconn.finish()` and returns `False`, and `stop` then cancels the task. A check that is still connecting is cancelled too.

### A cap on concurrent work

A semaphore is a counter of free slots. A task takes a slot before it starts and gives it back when it ends, and other tasks wait when none is free.

`is_reachable` keeps one `asyncio.Semaphore(4)` per event loop in `slots`. The time spent waiting for a slot comes out of the same 8 second deadline, and the slot is released only after the check task has ended.

### A stalling proxy in the tests

A stopped database is easy to test. A connection that stays open and never answers is not, so a test can put a small proxy between the app and the database and have it stop passing data on demand.

`StallingProxy` forwards TCP to the Compose Postgres and drops the client's data once it sees `select 1`. One test checks that four stalled calls answer `false` within 10 seconds and that four later calls answer `true`, on both asyncio and uvloop.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

The project owner can ask a running backend whether its database answers, where `health` answers `ok` without touching the database.

```mermaid
flowchart LR
  subgraph Before
    A1[Owner sends health] --> A2[Reply ok, database or not] --> A3[Read logs to find a dead database]
  end
  subgraph After
    B1[Owner sends databaseReachable] --> B2{Reply}
    B2 -->|true| B3[Database answers]
    B2 -->|false| B4[Read the warning for the error class]
    B1 -->|no reply| B5[Backend is the problem]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- Each call opens a new database connection: on a public field, this costs a connect per call and takes room in the Supabase session pooler's limit.
- The check does not use the app's pool: it can answer `true` while requests that wait on an exhausted or broken pool fail.
- Only 4 checks run at once: a burst against a slow database makes later calls answer `false`.
- A timed out query is not cancelled on the server: it can remain there after the app has let go of the connection.
- The deadline relies on lower-level psycopg access, `fileno()` and `pgconn.finish()`: a psycopg upgrade has to keep the proxy tests passing.
- The project configures no logging: the `database.unreachable` warning reaches stderr with no level or time of its own.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-22: the field is public, an exception to the rule that new fields need a token.
- 2026-12-22: each check that returns `false` writes one warning line with the exception class and no message.
- 2026-12-22: rate limiting, the footer line, and changes to the Render and Compose health checks are out of scope.
- Round 1: each check runs on its own connection, replacing the first plan's shared engine run on a thread pool.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** Closing the socket suits a short, read-only probe whose connection is thrown away afterwards, where a hard time limit matters more than a clean goodbye to the server.
- **Where it stops.** It does not fit writes or pooled connections that are reused, and it does not stop work already running on the server.
- **To practise.** Put the stalling proxy in front of a client you use, stall it after the connection opens, and see which of its timeouts fires, if any.

Keywords: `deadline` · `semaphore` · `fault injection`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
