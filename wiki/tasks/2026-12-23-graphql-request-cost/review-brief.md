# Review brief of graphql-request-cost

> [!NOTE] Draft
> Created `2026-12-23` · Updated `2026-12-23` · Round `4`

<!-- baozi-code-reviewer writes this file in the same round as review.md, from the
     code it read. review-html.sh renders it above the numbers it computes.
     Every claim comes from the code, the diff, or a file in this task folder.
     Keep each section to what a reviewer needs before merging. A section with
     nothing to say keeps its heading and stays empty, and the page leaves it
     out. Write a diagram as a mermaid fence. -->

## What this PR does
<!-- One sentence on the behavior that changes, then one mermaid flowchart of
     where the change runs and what it decides. -->

The backend now refuses a GraphQL request that is too large or too complex before checking it gets expensive, so one small anonymous request can no longer stop it for about 30 seconds.

```mermaid
flowchart TD
  P[POST] --> B{"Body over 65,536 bytes?"}
  B -->|yes| B1["HTTP 413"]
  W[WebSocket] --> M{"Message over 65,536 bytes?"}
  M -->|yes| M1["Connection closes"]
  G[GET] --> T{"Over 1,000 tokens?"}
  B -->|no| T
  M -->|no| T
  T -->|yes| R["BAD_REQUEST"]
  T -->|no| C{"Over 100 parts?"}
  C -->|yes| R
  C -->|no| V{"Other checks pass, within 5,000 comparisons?"}
  V -->|no| R
  V -->|yes| A["Answered"]
```

## Reviewer questions
<!-- Three to six questions a merger would ask about this change, answered
     from the code this round read, one bullet each, as
     `- <question>? → <answer in one to three words> · <one sentence of proof>`
     such as `- Can a stranger still learn the new name? → No · both routes
     check the viewer first.` Start the bullet with `(!)` when the answer is a
     risk the merger must weigh. Ask in the reader's words, not the code's. -->

- Can one anonymous request still freeze the backend? → None found · in round 4 the slowest of 594 designed and 2,784 random requests took 0.075 s on the development machine, where the reported one took about 30 s before.
- (!) Is it as fast on Render? → Not measured · production runs on the free plan and nobody measured its speed, so the task asks for under 0.25 s locally to leave room for a slower server.
- (!) Can many small requests at once still slow it down? → Yes · each request is now cheap, but no code limits how many one client sends, and `requirement.md` leaves that out of scope.
- (!) Is every acceptance criterion recorded as passed? → Not yet · round 4 ran the hostile and the normal requests against local backends and all 20 expectations held, but `test-report.md` still has an empty live check and AC1, AC3, AC5, and AC6 unticked.
- Does the web app need a change? → No · its GraphQL client reads only the error code, which stays, and its largest query has 23 tokens of the 1,000 allowed.
- Does Render need a new setting? → No · the limits are constants in the code and a flag in the start command of the `Dockerfile`, which only a start command set in the Render dashboard would bypass.

## Techniques
<!-- One H3 per technique the change uses. Its first paragraph says what the
     technique is, for a reader who has not met it. Its second paragraph says
     how this change uses it, with names and numbers from the code. -->

### Query cost limit

A GraphQL client writes its own query, so a short text can ask for a lot of work. A cost limit counts the pieces of a query first and refuses it when there are too many, before any slow step runs.

`RequestLimit` counts fields, fragment spreads, inline fragments, arguments, and the pieces of list and object values, up to 100 together. `RequestLimitFirst` runs it alone before every other rule, and stops parsing at 1,000 tokens. The library's own limit on comparing pairs of fields drops to 5,000, because the reported request used 242,552.

### Size limit at the door

A server can refuse a request by its size alone, without understanding what is in it. That is the cheapest check, so it comes first.

`RequestBodyLimitMiddleware` answers HTTP 413 to a POST body over 65,536 bytes, also when the body arrives in chunks with no stated length. It sits inside the CORS middleware, so a browser can still read the refusal. Uvicorn closes a WebSocket connection on a larger message through `--ws-max-size 65536`.

### Remembering a result

When the same input is processed again and again, the program can keep the first result and reuse it. This is called memoization.

The rule that compares fields printed both argument values again at each comparison, which let a POST body under 64 KB take 5.19 s. An `lru_cache` of 100 entries around `stringify_value` prints each value once, and the same shape takes 0.05 s.

### Looking up by identity

Two objects can be equal, with the same content, and still be two different objects. A lookup by identity asks "is this the same object?" and never reads the content.

Without line and column numbers, two groups of fields with the same text became equal, so the library checked one with the types of the other. `FieldsByIdentity` stores each group under its `id()`. That keeps them apart, and it also avoids reading a whole group again at each comparison.

### Cutting text where it is stored

Shortening a message just before it is sent does not free the long original, which is already in memory. The cut has to happen where the message is first kept.

`ShortMessages` wraps the function that collects errors and cuts each message to 1,000 characters. The memory that one hostile request keeps drops from 34.2 to 0.7 MB. `CodedErrors` applies the same cut to the reply, and `ShortErrorLog` writes at most 300 characters to the log.

## Business flow
<!-- One sentence on what changes for a user or developer, then one mermaid
     flowchart with a Before and an After subgraph. -->

Users and the health check of Render keep getting answers while someone sends a hostile request, and a developer who writes a very large query now gets a refusal.

```mermaid
flowchart LR
  subgraph Before
    A1["Hostile request of 2.4 KB"] --> A2["Backend busy for about 30 s"]
    A2 --> A3["Users and the health check wait"]
  end
  subgraph After
    B1["Hostile request of 2.4 KB"] --> B2["Refused within 1 s"]
    B2 --> B3["Users and the health check get answers"]
  end
```

## Trade-offs
<!-- One bullet per cost the change accepts, with the case where it shows. -->

- Large queries that worked before are refused. One request could read 99 dishes by id, and now reads 32 when they share one fragment of three fields. No screen reads more than one.
- Errors no longer give the line and column of the problem, except for a syntax error. It shows when a developer looks for a mistake in a long query.
- The code replaces two internals of graphql-core, `MAX_FIELD_COMPARISONS` and `stringify_value`. An upgrade can rename either, and `test_graphql_request_cost.py` is there to fail when that happens.
- The largest schema query of the type generator already uses 89 of the 100 parts, so a later version that asks for 12 more would be refused.
- A backend with `GRAPHQL_INTROSPECTION` set to `on` can still be slowed by schema queries with repeated aliases. Only local and CI set it.
- Three suggestions stay open in `review.md`: argument values stay in memory after a request, estimated at 20 to 45 MB at worst, expected errors such as `Dish not found` still log a traceback, and one row of `docs/architecture/backend.md` claims too much.
- The branch also holds the dish spice level work, which is not in `dev` yet, so a pull request into `dev` carries both.

## Developer decisions
<!-- One bullet per choice the developer made, with its date or round first,
     such as `- 2026-11-18: ...` or `- Round 1: ...`. -->

- 2026-12-23: Limit each source of cost, instead of accepting only a list of known queries. A list would tie every new query to a frontend and a backend deploy in the right order.
- 2026-12-23: Not move the checks to a worker thread, because one request would still use the same 31 s of CPU.
- 2026-12-23: Drop the separate limit of 100 aliases, because every alias is on a field and the field limit covers it.
- 2026-12-23: Print each argument value once, after the build found a shape that the planned limits let through.
- Round 1: Cut error messages in the reply at 1,000 characters, after a 64 KB request got a 39 MB reply.
- Round 1: Look up groups of fields by identity, after the review found a valid query refused and an invalid one accepted.
- Round 2: Leave out the traceback only for a query nested too deep, so a resolver that recurses without end can still be found in the log.
- Round 3: Cut the messages of every rule through the validation context, not by patching the library's base rule as the review proposed. Some rules skip that class, and a patch would affect the whole process.

## What to learn
<!-- Three bullets that start with **Where it fits.**, **Where it stops.**,
     and **To practise.**, then one line: Keywords: `one` · `two` · `three` -->

- **Where it fits.** Any public endpoint where the caller decides how much work the server does, such as GraphQL, search filters, or regular expressions. Find each factor that multiplies the cost, and give each one its own limit.
- **Where it stops.** These limits bound one request, not the number of requests, and they hold only for the costs that were measured. A new rule, a new kind of argument, or a library upgrade needs a new run of `live/measure.py`.
- **To practise.** Take one query at the limits from `AT_THE_LIMITS` in `test_graphql_request_cost.py`, remove one limit in a local copy, and see which test fails and how long the request takes.

Keywords: `query cost limit` · `denial of service` · `event loop` · `memoization` · `object identity`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Review](review.md)
- [Requirement](requirement.md)
- [Plan](plan.md)
- [Root cause report](root-cause.md)
