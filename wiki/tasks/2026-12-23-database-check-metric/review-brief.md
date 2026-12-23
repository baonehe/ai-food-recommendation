# Review brief of database-check-metric

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Round `1`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

The backend now counts every failed database check, and the new public GraphQL field `databaseCheckFailures { count since }` returns that count and the time the counting started.

```mermaid
flowchart TD
  A["databaseReachable query"] --> B["is_reachable in database_status.py"]
  B --> C{"Check ends how?"}
  C -->|"select 1 answers"| D["Return true, count unchanged"]
  C -->|"error, or 8 seconds pass"| E["Add 1 to failures.count"]
  E --> F["Log database.unreachable with the error class"]
  F --> G["Return false"]
  C -->|"cancelled"| H["No count, no log line"]
  I["databaseCheckFailures query"] --> J["Read count and since from memory"]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- Does the existing database check behave differently? → No · `is_reachable` gains one line, `failures.count += 1`, and keeps its result, its 8 second limit, and its log line.
- Can the count and the log disagree? → No · both happen in the same `except Exception` branch with no `await` between them, and a test matches two failures to two lines in the stderr of a real Uvicorn process.
- Can the reply leak a password or an error message? → No · it holds only a number and a time, and the log line still holds only the error class.
- (!) Can a stranger read it, or push the count up? → Yes, both · the field needs no token, so anyone can see when the backend last started, and anyone can send failing checks while the database is down or slow.
- (!) Does a count of 0 mean the database stayed up? → No · checks run only when a page is open and visible or someone sends the query, and a restart sets the count back to 0.
- (!) Is there one count for the whole service? → Per process · the count lives in the memory of one process, and nobody has confirmed that `WEB_CONCURRENCY` is unset or 1 on Render.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### A counter with a start time

A counter is a number that only goes up while a process runs and returns to 0 when it restarts. The number means little alone, so it is read together with the time the counting began.

`CheckFailures` holds `count`, which starts at 0, and `since`, which is `datetime.now(UTC)` when Python imports `database_status`. The field returns both, with `since` as ISO 8601 text, so a later `since` shows that a restart reset the count.

### Counting where the failure is handled

When one branch of the code handles every failure, counting inside that branch counts each failure once and misses none.

`is_reachable` has one `except Exception` branch, and it is the only place that returns `false`. In Python, `asyncio.CancelledError` is not an `Exception`, so a cancelled check skips the branch and is neither counted nor logged.

### Testing against a real process

Tests that share one process also share its memory, so they can compare a rise in a counter but cannot rely on an exact starting value.

Most new tests compare the count before and after. Two tests start Uvicorn on a free port with an unreachable database, which proves the exact 0, the start time, the reset after a restart, and the log lines on stderr.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

The project owner can ask the running backend whether database checks have failed, instead of watching the footer or starting from the log, and app visitors see no change.

```mermaid
flowchart LR
  subgraph Before
    A1["A database check fails"] --> A2["Footer shows it to whoever is watching"]
    A1 --> A3["One line in the backend log"]
    A3 --> A4["Owner has to think of searching the log"]
  end
  subgraph After
    B1["A database check fails"] --> B2["Footer and log line, as before"]
    B1 --> B3["Count goes up by 1"]
    B3 --> B4["Owner sends one query, no sign-in"]
    B4 --> B5["Reads how many failed, and since when"]
    B5 --> B6["Searches the log for the error class"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- The count is lost on a restart. It shows after a deploy, a crash, or when Render stops the idle service, and the log is then the only record.
- The count measures failed checks, not outages. One outage watched by many open pages raises it many times, and an outage nobody watched leaves it at 0.
- A check can fail while the database is up. At most four checks run at once, so one that waits 8 seconds for its turn counts as a `TimeoutError`.
- The field is one more public exception to the token rule. Anyone can follow `since` to see deploys, crashes, and idle stops, which the approved spec accepts.
- The new tests take real time. One waits the full 8 seconds, and two start Uvicorn and allow it up to 30 seconds on a slow machine.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-23: Keep the count at module level in `database_status.py`, beside the log line, instead of in an object the app creates at startup. That needs no startup handler and no new parameter on `is_reachable`.
- 2026-12-23: Add no metrics library such as `prometheus-client`, because it is a new dependency and nothing here would collect its numbers.
- 2026-12-23: Make the waiting-check test start with a full queue, `Semaphore(0)`, instead of taking the four slots one by one as the plan said.
- 2026-12-23: Show the query in `docs/deploy.md` as a POST with a JSON body, so it reads as written, although the older check on that page uses an encoded GET.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** A count in memory suits a service with one process, where one person asks by hand and the log keeps the detail.
- **Where it stops.** It stops being enough with several processes, with history that must survive a restart, or when someone needs an alert. Those need a store or a metrics system outside the process.
- **To practise.** Stop the local database, send `databaseReachable` three times, and read `databaseCheckFailures`. Then restart the backend, read it again, and compare `since`.

Keywords: `counter reset` · `process-local state` · `asyncio.CancelledError`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [Review](review.md)
- [Test report](test-report.md)
- [database-check-metric spec](../../specs/database-check-metric.md)
