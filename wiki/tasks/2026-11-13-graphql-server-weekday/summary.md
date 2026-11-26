# Summary of graphql-server-weekday

> [!NOTE] Draft
> Created `2026-11-13` · Updated `2026-11-13` · Kind `feature` · Risk `low`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets a field `serverWeekday: String!`, resolved by `server_weekday` after `server_date`. It returns `WEEKDAY_NAMES[datetime.now(UTC).weekday()]`, where `WEEKDAY_NAMES` is a constant tuple of the seven English names with Monday first. A fixed tuple keeps the value English on every host, which `strftime("%A")` does not, because `%A` follows the host's `LC_TIME`. The resolver reads no database and calls no service.

```text
Query.serverWeekday
  └─ WEEKDAY_NAMES[datetime.now(UTC).weekday()]   Monday = 0 ... Sunday = 6
```

Read closely: the tuple order in `schema.py` (Sunday first would shift every name by one day) and the four tests in the new `apps/backend/tests/test_server_weekday.py`.

## Why

The client asked for a GraphQL field that returns the server's weekday in UTC, in English, with tests. The backend has `serverTime` and `serverDate` but no weekday, so a caller has to compute it from the date.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ serverWeekday }` returns HTTP 200 with no `errors`, and `data.serverWeekday` is one of `Monday`, `Tuesday`, `Wednesday`, `Thursday`, `Friday`, `Saturday`, `Sunday`. · Evidence: `test_server_weekday_is_one_of_the_seven_english_names` passed in the 30-test backend run
- [x] `data.serverWeekday` is the weekday name of the UTC date read before the request or of the UTC date read after it. · Evidence: `test_server_weekday_is_the_name_of_a_utc_date_read_around_the_request` passed in the 30-test backend run
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.serverWeekday` and no `errors`. · Evidence: `test_server_weekday_returns_when_the_database_refuses_connections` passed in the 30-test backend run
- [x] The query `{ serverWeekday { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_server_weekday_with_a_sub_selection_reports_bad_request` passed in the 30-test backend run
- [x] The existing tests in `apps/backend/tests/` (`test_app_info.py`, `test_health.py`, `test_app_title.py`, `test_app_version.py`, `test_server_time.py`, `test_server_date.py`) still pass. · Evidence: the same run printed `30 passed`, which is the 26 existing tests plus the 4 new ones

## Tests

Run on 2026-11-13 from the project root, each command alone:

- `docker compose exec backend uv run pytest`: 30 passed in 2.97 s.
- `docker compose exec frontend npm test`: 14 passed in 1 file.
- `docker compose exec backend uv run ruff check`: all checks passed.
- `docker compose exec backend uv run ruff format --check`: 15 files already formatted.
- `docker compose exec backend uv run mypy app`: no issues found in 6 source files.
- `docker compose exec frontend npm run lint`, `npm run format:check`, and `npx tsc --noEmit`: all clean.

Not tested:

- The deployed service and the real server clock. The tests post to `TestClient(app)`.
- All seven index-to-name pairs. Pinning them needs a clock seam, which the requirement rules out. The before-or-after test catches a wrong order only on days when the test's own tuple and the schema's tuple disagree.
- A host whose zone is not UTC. A weekday taken in the local zone differs from the UTC weekday only there.
- A production build. `knowledge-base/operations/commands.md` records no build command.

## Evidence

None recorded.

## Merge danger

The field only adds to the schema. Strawberry runs a resolver only for a selected field, so a query that does not select `serverWeekday` gets the same response as before. The new module constant `WEEKDAY_NAMES` shadows no name in `schema.py`, which a read of the file on 2026-11-13 confirmed.

Dependents found by searching `apps/` for `graphql/schema`, `from app.graphql`, and `serverWeekday`:

- `apps/backend/app/main.py:7` imports `schema` and mounts it at `/graphql` on line 20. It reads no field, so it is unaffected.
- The six existing backend test files post only their own queries. Breakdown item 3 reruns all 26 tests, which printed `26 passed` on 2026-11-13.
- `apps/frontend` sends `appInfo` only. Its next codegen run adds `serverWeekday` to the generated `Query` type, and no frontend code reads it.

## Handover checklist

- [x] Acceptance criteria · Evidence: all five criteria above are ticked with a passing test each
- [x] Lint, type check, tests · Evidence: the six lint and type commands and both test suites under Tests exited clean. Build: Not verified, because `operations/commands.md` records no build command, so no build output exists
- [x] Architecture, design system, API contract · Evidence: `review.md` is Cleared at round 1 with no 🔴 finding, and `review-gate.sh` exited 0
- [x] Tests for new behavior · Evidence: the one new behavior, `serverWeekday`, has four tests in `apps/backend/tests/test_server_weekday.py`
- [x] Secrets · Evidence: `diff-scope.sh` lists two paths, `schema.py` and `test_server_weekday.py`, and neither holds a key. `UNREACHABLE_URL` carries the placeholder password `hunter2`, copied from `test_server_date.py`
- [x] Documentation · Evidence: `grep` finds no `serverDate`, `serverTime`, or `serverWeekday` in `knowledge-base/` outside `tasks/`, and the diff touches no README, API doc, or ADR

## Decisions made without asking

None.

## Knowledge base updates

None. `sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer, and the diff contradicts no page. The `knowledge-base/api/` and `knowledge-base/domain/` directories do not exist, so no page covers a GraphQL field.

## Rollback

Two-way. Revert the commit. `serverWeekday` leaves the schema and nothing else depends on it.

## Deployment

None.

## Open items

- Test Result: 🟡 (design) `apps/backend/tests/test_server_weekday.py:11` and the fixture pair on lines 24-35 repeat `test_server_date.py:12-27`, and the same pair sits in `test_server_time.py`, `test_health.py`, and `test_app_info.py`. A `tests/conftest.py` would hold them once. It is outside this plan's scope, so it stays open and fits a follow-up task. This is the second task in a row to add a copy.
- Test Result: Not verified, a production build. `operations/commands.md` records no build command.
