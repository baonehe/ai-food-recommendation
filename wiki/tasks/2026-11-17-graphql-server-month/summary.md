# Summary of graphql-server-month

> [!NOTE] Draft
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk `high`

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a `serverMonth: String!` field. The resolver returns `MONTH_NAMES[datetime.now(UTC).month - 1]`, where `MONTH_NAMES` is a fixed tuple of the twelve English names placed after `WEEKDAY_NAMES`. A tuple replaces `strftime("%B")` because `%B` follows the host `LC_TIME` and could return `novembre` on a French host. The resolver reads the clock only, so it answers while Postgres is down. A new `README.md` at the repository root has one line about the field.

```text
apps/backend/app/graphql/schema.py
  + MONTH_NAMES = ("January", ..., "December")
  + Query.server_month() -> MONTH_NAMES[datetime.now(UTC).month - 1]
apps/backend/tests/test_server_month.py   (new, 4 tests)
README.md                                 (new, 1 line)
```

Read closely: the `- 1` in the index, and the copied `client` and `unreachable_database` fixtures in `test_server_month.py`.

## Why

The project owner wants one more UTC clock field in the GraphQL API after `serverTime`, `serverDate`, and `serverWeekday`. Without it, a client has no way to read the server month.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ serverMonth }` returns HTTP 200 with no `errors`, and `data.serverMonth` is one of the twelve names `January` to `December`. · Evidence: `test_server_month_is_one_of_the_twelve_english_names` passed in `docker compose exec backend uv run pytest` (34 passed)
- [x] `data.serverMonth` is the month name of the UTC date read before the request or of the UTC date read after it. · Evidence: `test_server_month_is_the_name_of_a_utc_month_read_around_the_request` passed in the same run
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverMonth` and no `errors`. · Evidence: `test_server_month_returns_when_the_database_refuses_connections` passed in the same run
- [x] The query `{ serverMonth { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_server_month_with_a_sub_selection_reports_bad_request` passed in the same run
- [x] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`, `test_server_weekday.py`) still pass. · Evidence: the same run shows the 30 tests of those seven files passing, 34 passed in 2.88s

## Tests

Run from the project root on 2026-11-17, as the two halves of the full-suite line in `knowledge-base/operations/commands.md`:

- `docker compose exec backend uv run pytest`: 34 passed in 2.88s.
- `docker compose exec frontend npm test`: 14 passed in 1 file.

Not tested:

- The index-to-name pair of each of the twelve months. Pinning all twelve needs a clock seam, which the requirement rules out.
- The deployed service and the frontend client, because the frontend does not use the field in this task.
- A local-zone month in place of the UTC month. The two differ only near a month boundary on a host whose zone is not UTC, so the tests rarely catch it.
- A production build, because `operations/commands.md` records no build command.

## Evidence

None recorded.

## Merge danger

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverMonth` gets the same response as before. The new module constant `MONTH_NAMES` shadows no name in `schema.py`, which a read of the file on 2026-11-17 confirmed.

Dependents found by searching `apps/backend/app`, `apps/backend/tests`, and `apps/frontend/src` for `graphql.schema`, `from app.graphql`, `serverMonth`, and `server_month` on 2026-11-17:

- `apps/backend/app/main.py` imports `schema` and mounts it at `/graphql`. It reads no field, so it is unaffected.
- The seven existing backend test files post only their own queries. Breakdown item 3 reruns all 30 tests, which printed `30 passed` on 2026-11-17.
- `apps/frontend/src` has no `serverMonth`. Its next codegen run adds `serverMonth` to the generated `Query` type, and no frontend code reads it.

## Handover checklist

- [x] Acceptance criteria · Evidence: five of five criteria ticked above, each with a passing test
- [x] Lint, type check, tests, build · Evidence: `ruff check` (All checks passed), `ruff format --check` (16 files already formatted), `mypy app` (no issues in 6 source files), `npm run lint`, `npm run format:check` (Prettier clean), and `npx tsc --noEmit` all exited 0, plus both test suites above. Not verified: build, because `operations/commands.md` records no build command
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared, and `sh .claude/scripts/review-gate.sh . 2026-11-17-graphql-server-month` exited 0 with no open 🔴 finding
- [x] Tests for new behavior · Evidence: `serverMonth` is the one new behavior, and `tests/test_server_month.py` holds four tests for it
- [x] Secrets · Evidence: `sh .claude/scripts/diff-scope.sh . 2026-11-17-graphql-server-month` lists `README.md`, `schema.py`, and `test_server_month.py`, so the diff holds no `.env` file. The only credential-shaped string is the placeholder `nobody:hunter2@127.0.0.1:1` in `test_server_month.py`, the same URL as `test_server_weekday.py:11`
- [x] Documentation · Evidence: `README.md` has a line about `serverMonth`. The project has no API docs page and no ADR for this change

## Decisions made without asking

- Added the heading `# AI food recommendation` above the README line, because `final-check.sh` fails MD041 on a file with no top-level heading. The title comes from the repository folder name. To undo, delete the heading line and the file fails that check again.

## Knowledge base updates

None. `sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer. The diff holds no new business rule, schema meaning, environment variable, hard-to-reverse decision, slow diagnosis, or project term. The knowledge base has no `api/` or `domain/` page that the new field could contradict.

## Rollback

Two-way. Revert the commit. `serverMonth` leaves the schema and nothing else depends on it. Revert the `README.md` line in the same change, so the README does not describe a field that no longer exists.

## Deployment

None.

## Open items

- Danger: `README.md` entered the scope after the fact through `plan.md:40`, while `requirement.md:41` and `plan.md:8` name only the two backend files, so reverting the schema commit alone leaves a stale README line (🟢, `review.md`)
- Test Result: `test_server_month_returns_when_the_database_refuses_connections` records no engine access, so it passes for any resolver that returns without touching `get_engine` (🟢, `review.md`)
- Test Result: build not verified, because `operations/commands.md` records no build command
