# Plan for database-check-metric

> [!SUCCESS] Approved
> Created `2026-12-23` · Updated `2026-12-23` · Kind `observability` · Risk `high` · Requirement `1240477528 6471`

## Agreed scope

Files: the seven paths under **Files to touch**.

In scope: the public field `databaseCheckFailures { count since }`, one count per failed database check, and the two documents that describe the field and the log search.

Out of scope: everything under **Out of scope** of the requirement, any change to the log line or to `databaseReachable`, a metrics library, and the frontend.

## Options considered

### Option A: count beside the log line

`app/services/database_status.py` holds one `CheckFailures` value with `since`, set when the module is imported, and `count`, raised in the same branch that writes `database.unreachable`. A new resolver returns both.

Cost: one more piece of state at module level, beside `slots`. Tests in one process share it, so they compare the rise and not the total, and an exact 0 needs a new process.

### Option B: count in an object the app owns

A lifespan handler in `main.py` creates the object when the server starts, and the GraphQL context hands it to both resolvers. Each app instance then has its own count, and tests start from 0.

Cost: a lifespan handler, a `context_getter`, and a new parameter on `is_reachable`, none of which the backend has today. `ASGITransport` in the current tests does not run a lifespan, so those tests need another way to create the object.

### Recommendation

Option A, because the count and the log line share one branch with no `await` between them, so they cannot drift apart, which AC9 asks for. A metrics library such as `prometheus-client` was not taken as an option: it is a new dependency, and nothing here scrapes it.

## Breakdown

1. `databaseCheckFailures: DatabaseCheckFailures!` returns `count: Int!` and `since: String!` from `database_status.failures`, a `CheckFailures(since: datetime, count: int = 0)` created at import with `datetime.now(UTC)`. The resolver is a plain `def`, and `since` uses `isoformat()`. Tests: a new Uvicorn process with a stopped database answers 0 and a `since` between its launch and its first accepted request, two reads open no connection and return the same count with no `errors`, a wrong token gives the same reply, and the error for a misspelled field names the type `DatabaseCheckFailures` (AC1, AC4, AC5, AC6)
2. Each check that returns `false` raises `failures.count` by 1, in the `except Exception` branch of `is_reachable`, beside the log line. Tests: three failures and one success with the same `since` throughout, 20 failures at once, both fields in one request, three aliases, a check that waits 8 seconds for a slot, and a restart whose stderr holds one line per failure. The existing test of the four failure classes also checks a rise of 1. A guard kept beside them: a check cancelled in the ping or while it waits for a slot adds nothing (AC2, AC3, AC7, AC8, AC9, AC10, AC11)
3. `docs/technical-design.md` lists the field and its type in the schema block, describes it in the text on public fields, and names it as an exception in the `UNAUTHENTICATED` row. Test: a wording test for the three places (AC12)
4. `docs/deploy.md` gets a section with the `curl` query, what resets the count, including Render stopping the idle service, that 0 can also mean no check ran, and the log search for `database.unreachable`. It also says that the class `TimeoutError` can come from a full queue of checks while the database is up, and that the project has not recorded how long Render keeps a log. Test: a wording test that reads only this section, for the query, the restart, the idle stop, and the search (AC13)

## Proof

- AC1 → `apps/backend/tests/test_database_check_failures.py::test_a_new_process_has_counted_nothing_since_it_started`
- AC2 → `apps/backend/tests/test_database_check_failures.py::test_each_failed_check_adds_one_and_a_successful_one_adds_nothing`
- AC3 → `apps/backend/tests/test_database_check_failures.py::test_a_restart_starts_again_from_zero`
- AC4 → `apps/backend/tests/test_database_check_failures.py::test_reading_the_count_opens_no_database_connection`
- AC5 → `apps/backend/tests/test_database_check_failures.py::test_a_wrong_token_gives_the_same_reply`
- AC6 → `apps/backend/tests/test_database_check_failures.py::test_a_misspelled_field_is_a_bad_request_that_names_the_type`
- AC7 → `apps/backend/tests/test_database_check_failures.py::test_twenty_failures_at_once_add_twenty`
- AC8 → `apps/backend/tests/test_database_check_failures.py::test_one_request_can_hold_both_fields`, and `::test_three_aliases_add_three`
- AC9 → `apps/backend/tests/test_database_reachable.py::test_returns_false_and_logs_the_class_when_the_database_fails`, and the stderr check of `apps/backend/tests/test_database_check_failures.py::test_a_restart_starts_again_from_zero`
- AC10 → `apps/backend/tests/test_database_check_failures.py::test_a_check_that_waits_out_its_time_adds_one`
- AC11 → `apps/backend/tests/test_database_check_failures.py::test_a_cancelled_check_adds_nothing`
- AC12 → `tests/test_ci_workflow.py::DatabaseCheckDocsTest::test_the_design_lists_the_public_field`
- AC13 → `tests/test_ci_workflow.py::DatabaseCheckDocsTest::test_the_deploy_page_shows_the_query_the_reset_and_the_search`

## Constraints met

- C1 → a field on the existing GraphQL `Query`, with no permission check (item 1)
- C2 → `is_reachable` gains one line and keeps its result, its deadline, and its log call. The existing tests run unchanged except one added assertion (item 2)
- C3 → the reply holds a number and a time, and the log line stays the class name alone (item 2)
- C4 → a value in the memory of the process, created at import (item 1)
- C5 → no file under `apps/frontend/` changes (item 1)
- C6 → the branch starts from `dev`, and the pull request targets `dev` (item 1)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/backend/app/services/database_status.py`: the count, its start time, and the rise per failed check
- `apps/backend/app/graphql/schema.py`: the type and the field
- `apps/backend/tests/test_database_check_failures.py`: new tests of the field, the count, and the process
- `apps/backend/tests/test_database_reachable.py`: the test of the four failure classes also checks a rise of 1
- `docs/technical-design.md`: the field in the contract and in the token rule
- `docs/deploy.md`: how to read the count and find earlier failures
- `tests/test_ci_workflow.py`: wording tests for the two documents
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/services/database_status.py:8-11`: state at module level
- `apps/backend/app/services/database_status.py:46-48`: the only branch where a check fails, which both counts and logs
- `apps/backend/app/graphql/schema.py:202-204`: an output type with annotated snake_case attributes
- `apps/backend/app/graphql/schema.py:228-230`: a plain `def` field that returns `isoformat()` of a UTC time
- `apps/backend/tests/test_database_reachable.py:29-34`: reading the captured warnings
- `apps/backend/tests/test_database_reachable.py:64-82`: `HangingPing`, for the cancelled and the waiting check
- `apps/backend/tests/test_database_reachable.py:133-141`: `post_all`, for requests at the same time
- `apps/backend/tests/test_graphql_request_cost.py:11`: importing helpers from another test module. Import plain helpers only, never fixtures
- `apps/backend/tests/conftest.py:48-56`: starting a module in a new process with its own `DATABASE_URL`. The Uvicorn test needs `Popen`, a free port, and stderr sent to a file in `tmp_path`
- `apps/backend/tests/conftest.py:63-74`: `use_database`, which points the app at another URL and clears the engine cache
- `tests/test_ci_workflow.py:99-107`: a wording test for a page

Test details the code does not show:

- `test_reading_the_count_opens_no_database_connection` sets `DATABASE_URL` to a listening socket of its own, and a non-blocking `accept()` after the query raises `BlockingIOError`. It then sends `databaseReachable` and accepts a connection, which proves the socket would have shown one.
- `test_a_check_that_waits_out_its_time_adds_one` takes all four slots of the running loop itself, so only the waiting check fails, and `ping` never runs.
- `test_a_restart_starts_again_from_zero` compares the `database.unreachable` lines of stderr with the exact expected list, and finds no password, user name, or `postgresql` in the whole of stderr. It does not search for `127.0.0.1`, because Uvicorn prints its own address there.
- The wording test of `docs/deploy.md` cuts out the new section first, because line 53 of that page already mentions the idle stop.

## Blast radius

The change is safe because the failure branch of `is_reachable` runs exactly once per `false`, and never for a cancelled check. Checked by running the current code in the backend container, with a recorder in place of the logger: 20 requests at once against a stopped database gave 20 calls, three aliases gave 3, and five cancelled checks, four in the ping and one waiting for a slot, gave 0.

- The footer query `apps/frontend/src/graphql/database-status.graphql` reads only `databaseReachable`, whose type and result stay. Checked by reading
- Generated types in `apps/frontend/src/gql/` hold types for the app's own operations only, and even `AppInfo` has no type of its own there. A field no operation uses should change nothing. Checked by reading, and the **Codegen drift** step of CI runs it
- `apps/backend/tests/test_app_version.py:24` reloads `app.main` but not `database_status`, so `since` stays. Checked by reading
- Uvicorn configures only its own loggers (`uvicorn/config.py:109-112`), so the warning reaches stderr through Python's default handler. Not run yet: the process test of item 2 proves it
- `docs/architecture/README.md:294` and `docs/architecture/backend.md:429` exempt "the public system fields" from the token without naming them, so they stay true. Checked by reading

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`, and `python3 tests/test_ci_workflow.py`
- Base: `dev`

## Test seams

- The GraphQL endpoint through `TestClient` and `ASGITransport`: catches a wrong count, reply, or error code. It misses the exact 0 of a new process, because tests share one process
- A Uvicorn process on `127.0.0.1`: catches a wrong start time, a count that survives a restart, and a log line that never reaches stderr. It misses Render's own settings and its log viewer
- `is_reachable` called directly: catches a cancelled check that counts, which no HTTP request can trigger reliably. It misses nothing the endpoint adds, since the resolver only awaits it
- The text of the two documents: catches a missing field, query, or instruction. It misses a sentence that is wrong

## Signals

- Log: `database.unreachable` in `apps/backend/app/services/database_status.py`, fields `error_class`, level warning. It exists today and does not change
- Metric: `databaseCheckFailures.count` counter, labels none, for how many database checks failed since `since`. The project owner reads it by hand through GraphQL

## Abuse cases

- A caller with no token or a wrong token → item 1. The field is public by the approved spec, and it returns only a number and a time
- A misspelled or invalid selection → item 1
- A caller who sends many checks at once or many aliases to raise the count → item 2. The count stays exact, and the limits on a request still apply. Rate limiting is out of scope
- A failure whose message holds the password → item 2

## Risks

- Riskiest: item 1, because the start time depends on when a real Uvicorn process imports the module, and the probe did not run that. Its process test runs first
- The new field is one more public exception to the token rule (K1). `databaseReachable` shows only the present. This field shows anyone how many checks failed and when the backend last started, which reveals deploys, crashes, and idle stops. The approved spec makes it public
- A few anonymous requests with many aliases can fill the four slots, so the checks behind them time out and count while the database is up. The spec names the waiting check as E8, but its Out of scope mentions such callers only while the database is down or slow. This plan adds no protection, and item 4 tells the owner how to read `TimeoutError`
- Uvicorn starts more processes when `WEB_CONCURRENCY` is above 1 (`uvicorn/config.py:358-359`), and each would keep its own count. The repository does not set it, and Render's own value was not checked. After the deploy, a `since` that changes between queries with no restart shows the problem
- The process tests wait for Uvicorn to start, so a loaded CI machine could time out. They poll for up to 30 seconds
- The wait test takes 8 seconds of real time, like the existing deadline tests

## Rollback

Two-way. Revert the commit. Nothing is stored, and no client in the repository uses the field.

## Related

- [Requirement](requirement.md)
- [database-check-metric spec](../../specs/database-check-metric.md)
- [Structure the backend as ports and adapters](../../decisions/2026-12-18-structure-the-backend-as-ports-and-adapters.md)
