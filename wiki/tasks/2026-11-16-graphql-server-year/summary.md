# Summary of graphql-server-year

> [!NOTE] Draft
> Created `2026-11-16` · Updated `2026-11-16` · Kind `feature` · Risk `low`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a `server_year` resolver that returns `datetime.now(UTC).year`, which Strawberry publishes as `serverYear: Int!`. The resolver reads the clock only, so it answers while Postgres is down. `apps/backend/tests/test_server_year.py` adds four tests that post to `/graphql` through `TestClient`. Read the second test closely. It asserts `before <= serverYear <= after` around one request, which is how it checks a value that changes with time without a clock seam.

## Why

The client asked for a GraphQL field that returns the current UTC year as an integer, with tests. Without it, a client of the API has no field to read the server's year from.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ serverYear }` returns HTTP 200 with no `errors`, and `data.serverYear` is an integer, not a string or a boolean. · Evidence: `test_server_year_is_an_integer` passed in `docker compose exec backend uv run pytest`, and it checks `type(value) is int`
- [x] `data.serverYear` is the year of the UTC date read before the request or of the UTC date read after it. · Evidence: `test_server_year_lies_between_two_readings_of_the_utc_year` passed in the same run
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverYear` and no `errors`. · Evidence: `test_server_year_returns_when_the_database_refuses_connections` passed in the same run
- [x] The query `{ serverYear { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_server_year_with_a_sub_selection_reports_bad_request` passed in the same run
- [x] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`, `test_server_weekday.py`) still pass. · Evidence: the same run printed `34 passed`, which are the 30 tests that passed on the base plus the 4 new ones

## Tests

- `docker compose exec backend uv run pytest`: `34 passed in 3.12s`.
- `docker compose exec frontend npm test`: `14 passed` in 1 file.
- `docker compose exec backend uv run ruff check`: `All checks passed!`. `ruff format --check`: `16 files already formatted`. `mypy app`: `Success: no issues found in 6 source files`.
- `docker compose exec frontend npm run lint`, `npm run format:check`, and `npx tsc --noEmit` all exited 0.

Not tested:

- The deployed service, the server clock itself, and the frontend client. The tests run in process through `TestClient`.
- One specific year. Pinning a year needs a clock seam, which the requirement rules out.
- A production build. `knowledge-base/operations/commands.md` records none.

## Evidence

None recorded.

## Merge danger

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverYear` gets the same response as before. The change adds no module constant and no import.

Dependents found on 2026-11-16 by searching `apps/backend/app`, `apps/backend/tests`, and `apps/frontend/src` for `graphql/schema`, `from app.graphql`, `serverYear`, and `server_year`:

- `apps/backend/app/main.py:7` imports `schema` and mounts it at `/graphql` on line 20. It reads no field, so it is unaffected.
- The seven existing backend test files post only their own queries. Breakdown item 3 reruns all 30 tests, which printed `30 passed` on 2026-11-16 before the change.
- `apps/frontend` sends `appInfo` only, and the search found no use of `serverYear`. Its next codegen run adds `serverYear` to the generated `Query` type, and no frontend code reads it.

## Handover checklist

- [x] Acceptance criteria · Evidence: all five criteria above have a passing test in the 34-test backend run
- [x] Lint, type check, tests, build · Evidence: the commands under Tests all passed on 2026-11-16. No build command exists, see Open items
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared and holds no open 🔴 finding, and `sh .claude/scripts/review-gate.sh . 2026-11-16-graphql-server-year` exited 0
- [x] Tests for new behavior · Evidence: `apps/backend/tests/test_server_year.py` holds four tests for the one new field
- [x] Secrets · Evidence: the changed paths are `schema.py` and `test_server_year.py`, with no `.env` file. The only credential-like text is the dummy `hunter2` in `UNREACHABLE_URL`, which the sibling tests already use
- [x] Documentation · Evidence: `knowledge-base/` has no `api/` or `domain/` page that the field touches, and the diff changes no README or ADR

## Decisions made without asking

- The simplify subagent reviewed the uncommitted diff of the two scope files, not `<base>..HEAD` with `<base>` = `8dd8bac`. The task is not committed, so that range holds only earlier tasks' commits and omits this change. Undo: run `simplify` with `8dd8bac..HEAD` after the commit.
- The simplify subagent changed nothing. It skipped the repeated `client` and `unreachable_database` fixtures, because a `conftest.py` is outside the scope.
- /baozi-review gave the code-review, spec, and standards sources the range `8dd8bac..HEAD` limited to the three paths `diff-scope.sh` printed under `apps/backend`. The range also holds a Baozi upgrade under `.claude/` and work logs under `knowledge-base/`, which are not this task's code. Undo: rerun /baozi-review and pass the whole range.
- /baozi-review left out of `review.md` the nine code-review findings on `.claude/` scripts and templates, because they are outside the task's diff scope and only a Baozi upgrade changes `.claude/`. The report to the user lists them to send upstream. It also dropped the standards finding that the sub-selection test repeats the one in `test_server_weekday.py`, because `requirement.md` line 38 chose that test for this file. Undo: add them to `review.md` by hand.

## Knowledge base updates

None. `sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer. The diff adds no business rule, table, environment variable, command, or pattern that a `knowledge-base/` page records, and `knowledge-base/` has no `api/` or `domain/` page.

## Rollback

Two-way. Revert the commit. `serverYear` leaves the schema and nothing else depends on it.

## Deployment

None.

## Open items

- Danger: 🟡 `apps/backend/tests/test_server_year.py:15` repeats the `UNREACHABLE_URL`, `client`, and `unreachable_database` block that five other test files hold, so the suite has six copies. A change to the engine cache reset or to the unreachable URL needs six edits, and a missed copy keeps `get_engine` cached against the wrong `DATABASE_URL` in that file. Moving the block to `apps/backend/tests/conftest.py` fits a follow-up task, and the user has not decided on it
- Test Result: 🟢 `apps/backend/tests/test_server_weekday.py:12` holds `EXPECTED_NAMES`, a copy of `WEEKDAY_NAMES` from `apps/backend/app/graphql/schema.py:10-18`. It comes from the shipped task `2026-11-13-graphql-server-weekday`, keeping it is a fair choice, and the user has not decided on it
- Test Result: no production build was run, because `knowledge-base/operations/commands.md` records no build command
