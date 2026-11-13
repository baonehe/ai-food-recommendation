# Progress on graphql-server-date

> [!SUCCESS] Complete
> Created `2026-11-13` · Updated `2026-11-13` · Started at `66ef202f1bebdaaf7820bdb1ef514a8d8dc076e6`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write four tests in `apps/backend/tests/test_server_date.py`, one for each of the first four acceptance criteria: a format test, a range test, an unreachable database test, and a sub-selection test. Run them on the base. The first three fail with `Cannot query field 'serverDate' on type 'Query'`. The sub-selection test passes already, because the base answers `{ serverDate { x } }` with `data` null and `BAD_REQUEST` for the unknown field.
- [x] 2. Add the `server_date` field to `Query` in `apps/backend/app/graphql/schema.py` and import `UTC` and `datetime` from `datetime`. Watch all four tests pass.
- [x] 3. Run the full backend suite. It passes with 22 tests: the 18 that pass on the base, which cover criterion 5, and the 4 new ones.
- [x] 4. Run the lint and type check lines for the backend from `knowledge-base/operations/commands.md`. Both pass.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-ship copies it into the summary. -->

- On the base, `docker compose exec backend uv run pytest tests/test_server_date.py` gave `3 failed, 1 passed`. The format, range, and unreachable database tests failed with `Cannot query field 'serverDate' on type 'Query'`. The sub-selection test passed on its first run, as the plan expected, and it stays as the requirement states it.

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
