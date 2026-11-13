# Progress on graphql-server-weekday

> [!SUCCESS] Complete
> Created `2026-11-13` · Updated `2026-11-13` · Started at `c3a518ea0c00638f00012dee33903f067a58699e`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write four tests in `apps/backend/tests/test_server_weekday.py`: a name-set test, a before-or-after test, an unreachable database test, and a sub-selection test. Run them on the base and record that first run here.

First run of the four tests on the base (`docker compose exec backend uv run pytest tests/test_server_weekday.py -v`, 2026-11-13): 3 failed, 1 passed.

| Test | Result on the base | Reason |
| --- | --- | --- |
| `test_server_weekday_is_one_of_the_seven_english_names` | Failed | `Cannot query field 'serverWeekday' on type 'Query'`, code `BAD_REQUEST` |
| `test_server_weekday_is_the_name_of_a_utc_date_read_around_the_request` | Failed | `data` is `None` for the same unknown field, so indexing `data["serverWeekday"]` raised `TypeError` |
| `test_server_weekday_returns_when_the_database_refuses_connections` | Failed | `Cannot query field 'serverWeekday' on type 'Query'`, code `BAD_REQUEST` |
| `test_server_weekday_with_a_sub_selection_reports_bad_request` | Passed | The base answers `{ serverWeekday { x } }` with `data` null and `BAD_REQUEST` for the unknown field, as the plan expected |
- [x] 2. Add `WEEKDAY_NAMES` and the `server_weekday` field to `Query` in `apps/backend/app/graphql/schema.py`. Watch all four tests pass.
- [x] 3. Run the full backend suite. It passes with 30 tests.
- [x] 4. Run `ruff check`, `ruff format --check`, and `mypy app` for the backend. All pass.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-ship copies it into the summary. -->

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /baozi-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

## Blocked on
<!-- Questions waiting on the user or the client. -->
