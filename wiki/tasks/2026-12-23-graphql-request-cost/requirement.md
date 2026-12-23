# graphql-request-cost

> [!SUCCESS] Agreed
> Created `2026-12-23` · Updated `2026-12-23` · Kind `fix`

## What the client asked for

"bug: one unauthenticated GraphQL request of about 2.4 KB still blocks the backend for 22 seconds. The measurements and the direction of a fix are under Tried and failed in wiki/tasks/2026-12-22-dish-spice-level/progress.md. The goal is that no request within the accepted limits can hold the event loop for more than 1 second, while the frontend's queries, codegen, and introspection in local and CI still work. The branch is fix/graphql-request-limits and the base branch is dev. Do not push."

## What this actually means

Anyone on the internet can stop the backend for half a minute with one small request and no account. While it is stopped, every user waits and the host's health check gets no answer. After this change, the backend either answers a request or refuses it quickly, whatever its shape, and the app's own requests work as before.

```mermaid
flowchart LR
  A[Anonymous request] --> B{Within the size limit?}
  B -->|no| C[Refused before it is read as a query]
  B -->|yes| D{Within the shape limits?}
  D -->|no| E[Refused with BAD_REQUEST]
  D -->|yes| F[Checked and answered]
  C --> G[Health and other users keep getting answers]
  E --> G
  F --> G
```

## Affected users and systems

- Every user of the web app: the backend stays up
- Backend API: refuses more requests than today, before they cost anything
- Developers and CI: type generation and schema exploration keep working
- Render health check: keeps getting its answer

## Constraints

- C1: No request that reproduces the defect is ever sent to production
- C2: The work stays on `fix/graphql-request-limits`, its base is `dev`, and nothing is pushed
- C3: No new dependency
- C4: Production is protected with no new setting on Render
- C5: Schema exploration stays refused unless `GRAPHQL_INTROSPECTION` is `on`

## Acceptance criteria

- [ ] AC1: With production settings, each hostile request under **Test fixture** is refused within 1 second, and a `health` request sent while it runs returns `ok` within 1 second
- [ ] AC2: A test sends requests at the accepted limits by POST, and each is answered or refused within 1 second. The shapes are nested inline fragments, fragment spreads, conflicting fields, argument values, and many operations. The test also sends the reported request over POST, GET, and WebSocket
- [ ] AC3: `live/measure.py`, run against the changed schema with introspection off, finds no request that takes 0.25 seconds on the development machine. It times parsing, checking, answering, and logging of its designed shapes and of at least 1,000 random ones, each padded to 65,536 characters
- [ ] AC4: A query is refused with `BAD_REQUEST` and no data when it exceeds 1,000 tokens, or when its parts together exceed 100. A part is a field, a fragment spread, an inline fragment, an argument, a list or object literal, or an item in one. A part inside a fragment counts once, and a plain value such as `"1"` is no part of its own. A query of 100 plain fields is still answered, and 101 plain fields get the same message as today
- [ ] AC5: A POST body over 65,536 bytes is refused with HTTP status 413, a WebSocket message over 65,536 bytes closes that connection, and `health` still returns `ok` within 1 second
- [ ] AC6: `AppInfo`, `DatabaseStatus`, and `dish(id)` return the same data and error codes as before
- [ ] AC7: With `GRAPHQL_INTROSPECTION` set to `on`, the standard schema query returns the schema, and type generation leaves no change in the generated files
- [ ] AC8: Each error of a request writes at most 300 characters of its message to the log and no excerpt of the query, and an unexpected failure in a resolver still writes its traceback
- [ ] AC9: An error keeps its message, code, and path in the reply, and no longer holds `locations`, the line and column in the query. A syntax error may keep them

## Out of scope

- A limit on the number of requests per client, so many cheap requests at once can still slow the backend
- A backend with `GRAPHQL_INTROSPECTION` set to `on`, which only local and CI use: a schema query with repeated aliases stays slow there
- Repairing the older `graphql-ws` protocol, where every query already answers `Internal error`. The new limits still apply to it
- A size limit of its own for GET, because the server already refuses a URL of 500 KB and the limits on tokens and parts apply
- A query nested so deep that it answers `INTERNAL_ERROR` instead of `BAD_REQUEST`: it is refused quickly, only with the wrong code
- Upgrading graphql-core or Strawberry
- Releasing `dev` to `main`, which is what protects production

## Areas of concern

- K1: This branch also holds the dish spice level work, which is not in `dev` yet, so a pull request into `dev` carries both · Owner: the user · Resolved: stay on the branch the user named
- K2: The API contract allows 100 fields or 100 aliases today, and counting arguments lowers it for a query that reads many dishes by id, from 99 dishes in one request to 32 when they share one fragment of three fields · Owner: the user · Resolved: accept it, because no screen reads more than one dish by id
- K3: The production server may be much slower than the development machine, and its speed was not measured · Owner: the user · Resolved: require under 0.25 seconds locally (AC3)

## Open questions

## Questions asked

- Who asked and why now? The project owner, before `dev` is released to `main` (source: the request, and Noticed in the progress page of dish-spice-level)
- What does done look like? No accepted request holds the event loop for more than 1 second, and the app's queries, type generation, and local schema exploration still work (source: the request)
- Which branch? `fix/graphql-request-limits`, base `dev`, no push (source: the request)
- Lower the contract to 100 counted parts and 1,000 tokens? Yes, as recommended
- Fix the request size over POST and WebSocket in this task too? Yes, as recommended
- Leave out line and column numbers from errors? Yes, as recommended
- Is under 0.25 seconds locally enough margin for production? Yes, as recommended

## Recorded rules checked

None: the project has no `wiki/domain/` page. `wiki/SCOPE.md`, `wiki/ARCHITECTURE.md`, `wiki/CONVENTIONS.md`, `wiki/TESTING.md`, `wiki/GLOSSARY.md`, and the decision to use GraphQL were read, and nothing in them conflicts.

## Root cause

The backend limits only the fields and aliases of a query, while the cost of checking it multiplies with nesting, fragment spreads, argument values, and the length of its text, and the error log multiplies it again, see [the report](root-cause.md).

## Test fixture

- Accounts: none, the requests are anonymous
- Seed state: none, the hostile requests read no data
- Files: none
- Commit: `52b351f`, on the local Compose stack
- Address: temporary backends on `127.0.0.1` inside the backend container, on free ports

Steps:

1. Pipe `live/probe.py` into the backend container with the argument `failure`. It starts a backend with production settings, sends each hostile request, and sends `health` 0.2 seconds later
2. Pipe it again with the argument `success`. It sends the app's queries, then the standard schema query to a second backend with `GRAPHQL_INTROSPECTION` set to `on`

Before the change, the second run passed and the first one failed, as `live-before.tsv` records. The times are from `live/request-cost-failure-2.log`, with the five requests sent to five backends at once. The earlier 22 s was measured in process.

| Hostile request | Size | Time | `health` waited |
| --- | --- | --- | --- |
| 98 conflicting fields in 99 inline fragments, the reported one | 2,442 bytes | 29.656 s | 29.431 s |
| 334 unknown spreads in 99 inline fragments | 3,357 bytes | 2.897 s | 2.699 s |
| 100 fields of 100 arguments | 59,803 bytes | 4.548 s | 4.350 s |
| 50 fields of 100 list items in 40 inline fragments | 11,024 bytes | 20.887 s | 20.688 s |
| 98 conflicting fields after 62,400 line breaks | 64,050 bytes | 34.272 s | 34.073 s |

## Related

- [Root cause report](root-cause.md)
- [Plan](plan.md)
