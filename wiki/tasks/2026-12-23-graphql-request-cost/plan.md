# Plan for graphql-request-cost

> [!SUCCESS] Approved
> Created `2026-12-23` · Updated `2026-12-23` · Kind `fix` · Risk `high` · Requirement `1141973781 8135`

## Agreed scope

Files: the nine paths under **Files to touch**.

In scope: limits on the size, tokens, and counted parts of a request, a lower comparison budget, errors without line and column numbers, and a short error log.

Out of scope: rate limiting, backends with introspection on, the older `graphql-ws` protocol, the wrong code of a very deep query, library upgrades, and the release to `main`.

## Options considered

### Option A: bound every factor of the cost

One extension on the schema limits tokens before parsing and counted parts before the other rules. The comparison budget of graphql-core drops from 250,000 to 5,000. Parsing keeps no locations, so an error no longer costs time per node. A body limit sits in front of the schema for POST, and a message limit for WebSocket.

Cost: the contract gets stricter, errors lose `locations`, and a graphql-core upgrade with a new slow rule needs a new measurement. Measured in process on queries padded to 64 KB, the slowest of 1,338 random requests and 281 designed ones took 0.096 s.

### Option B: accept only known queries

The frontend build writes the list of its queries, and the backend refuses any other text before parsing it, unless introspection is on.

Cost: the strongest protection, but every new query then ships in two deploys, Vercel and Render, in the right order. The health check of Render and each manual query need an entry too, and the list needs a generator and a CI check that do not exist.

### Recommendation

Option A, because Option B ties the order of the frontend and backend deploys together for every new query. Running validation in a worker thread was not taken as an option: it would still spend the same 31 s of CPU on one request.

## Breakdown

1. `RequestLimit` counts fields, fragment spreads, inline fragments, arguments, and the parts of list and object literals together, up to 100, and the comparison budget is 5,000. Tests: each shape over the limit is refused before the fields are compared, and shapes at the limit finish within 1 second. The message for more than 100 fields stays as it is. Tests that already pass, kept beside it: 100 plain fields, the app's queries, and the standard schema query with introspection on (AC1, AC2, AC3, AC4, AC6, AC7)
2. A query over 1,000 tokens is refused while it is parsed, and parsing keeps no locations. Tests: 1,001 tokens are refused, the reported request over POST, GET, and WebSocket finishes within 1 second, and a refusal padded with line breaks to 64 KB does too. `test_conflicting_aliases_are_refused_before_they_are_compared` counts errors instead of locations (AC1, AC2, AC3, AC4, AC9)
3. The error log writes at most 300 characters of the message, and keeps the traceback of an unexpected error. Test: a conflicting query and a failing resolver, both read from the captured log (AC8)
4. A POST body over 64 KB gets HTTP status 413 before its JSON is read, with the CORS headers. Test: a body of 65,536 bytes is answered and one of 65,537 is refused (AC5)
5. Uvicorn closes a WebSocket connection on a message over 64 KB, set by `--ws-max-size 65536` in both start commands. Test: both commands hold the flag. The live drive sends the message (AC5)
6. The two documents state the limits, the reason for each, and that a new kind of cost needs a new measurement. No test: documentation only (AC4)

## Proof

- AC1 → `request-cost failure`
- AC2 → `apps/backend/tests/test_graphql_request_cost.py::test_a_request_at_the_limits_finishes_within_a_second`
- AC3 → `request-cost failure`, with `live/measure.py` run against the app's own schema
- AC4 → `apps/backend/tests/test_graphql_request_cost.py::test_a_request_over_a_limit_is_refused`
- AC5 → `apps/backend/tests/test_graphql_request_cost.py::test_a_body_over_64_kb_is_refused`, and `request-cost failure` for the WebSocket message
- AC6 → `request-cost success`
- AC7 → `apps/backend/tests/test_introspection.py::test_the_standard_introspection_query_answers_when_turned_on`, and `codegen success`
- AC8 → `apps/backend/tests/test_graphql_request_cost.py::test_the_error_log_is_short_and_keeps_tracebacks`
- AC9 → `apps/backend/tests/test_graphql_request_cost.py::test_an_error_holds_no_locations`

## Constraints met

- C1 → every hostile request goes to a test client or a temporary backend on `127.0.0.1` (item 1)
- C2 → commits stay on the current branch, and no item pushes (item 1)
- C3 → graphql-core, Strawberry, Starlette, and Uvicorn as installed have every setting used (item 4)
- C4 → the limits are constants in the code and flags in the image's start command (item 5)
- C5 → `IntrospectionOffByDefault` stays as it is, and its tests run unchanged except one count (item 2)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/graphql/schema.py`: the counted parts, the token limit, no locations, the comparison budget, and the short log
- `apps/backend/app/main.py`: the body limit
- `apps/backend/Dockerfile`: the WebSocket message limit in production
- `docker-compose.yml`: the same limit in local and CI
- `apps/backend/tests/test_graphql_request_cost.py`: new tests of the limits, the time, the log, and the body size
- `apps/backend/tests/test_introspection.py`: one assertion counts errors instead of locations
- `tests/test_ci_workflow.py`: both start commands hold the WebSocket limit
- `docs/architecture/backend.md`: the limits replace the list of open gaps
- `docs/technical-design.md`: the limits in the GraphQL contract
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:72-101`: a rule that counts nodes, run alone by `refuse_early`
- `apps/backend/tests/test_introspection.py:34-63`: sending one query over POST, GET, and WebSocket
- `apps/backend/tests/test_graphql_dish.py:220-245`: a slow rule that raises when it runs, and the check of a refusal
- `apps/backend/tests/test_database_reachable.py:29`: reading the captured log
- `apps/backend/app/main.py:14-19`: adding a middleware

## Blast radius

- `apps/frontend/src/lib/graphql-client.ts:33-34` reads only `errors[0].extensions.code`, so the missing `locations` do not reach it. Checked by reading
- Type generation: its largest schema query counts 89 of the 100 parts and 191 of the 1,000 tokens. Checked by running graphql-js in the frontend container
- `render.yaml:9` sends a GET query with one field. Checked by reading
- `apps/backend/tests/test_graphql_dish.py` sends 100 equal fields, which need 4,950 of the 5,000 comparisons, and a 10,000-character id. Checked by reading, and the full suite runs it
- `apps/backend/tests/test_dish_spice_level_migration.py:181` runs the start command of the image with a stub that ignores flags. Checked by reading

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`, and `python3 tests/test_ci_workflow.py`
- Base: `dev`

## Test seams

- The app through `TestClient`: catches a limit that is missing on POST, GET, or WebSocket. It misses Uvicorn's own limits
- A temporary Uvicorn in `live/probe.py`: catches a stalled event loop, through a `health` request sent at the same time, and the WebSocket limit. It misses the speed of the production server

## Replaced tests

- `test_conflicting_aliases_are_refused_before_they_are_compared` keeps its three cases. It counts one error instead of one location, because errors no longer hold locations

## Abuse cases

- Fields repeated inside nested inline fragments → item 1
- Unknown fragment spreads inside nested inline fragments → item 1
- Large list and object literals, and many arguments on repeated fields → item 1
- One long query of many tokens, or text padded with line breaks → item 2
- A request made to flood the error log → item 3
- An oversized POST body → item 4
- An oversized WebSocket message → item 5

## Risks

- Riskiest: item 1, because another shape could still multiply the cost below the limits. The random search of `live/measure.py` runs against the changed schema before the other items start
- The production server may be much slower than the development machine (K3). Its CPU share was not measured, and a run with 0.1 CPU was not permitted here
- `MAX_FIELD_COMPARISONS` is a global of graphql-core that its own comment allows changing. An upgrade could rename it, and the test of nested fields then fails on time
- A time limit in a test can fail on a loaded CI machine. The slowest measured case was 0.096 s, so 1 second leaves about ten times that
- The largest schema query counts 89 parts, so a later graphql-js that asks for 12 more would be refused. The test of the schema query and the type generation step catch it

## Rollback

Two-way. Revert the commits. No data and no stored state change, and no client depends on the refusals.

## Related

- [Requirement](requirement.md)
- [Root cause report](root-cause.md)
