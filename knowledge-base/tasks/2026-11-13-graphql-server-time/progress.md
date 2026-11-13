# Progress on graphql-server-time

> [!NOTE] In progress
> Created `2026-11-13` · Updated `2026-11-13` · Started at `3e8b48fc9d55ab3f265a53f728c70263bd28cacf`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write four tests in `apps/backend/tests/test_server_time.py`, one for each of the first four acceptance criteria. Run them on the base. The tests for criteria 1 to 3 fail with `Cannot query field 'serverTime' on type 'Query'`. The test for criterion 4 passes already.
- [x] 2. Add the `server_time` field to `Query` in `apps/backend/app/graphql/schema.py` and import `UTC` and `datetime` from `datetime`. Watch all four tests pass.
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

- The test for criterion 4 (`test_server_time_with_a_sub_selection_reports_bad_request`) passed on its first run, before the field existed, as the plan's Answered up front predicted. It is kept as the requirement states it.
- The two fixtures `client` and `unreachable_database` are repeated from `test_health.py`, because no `conftest.py` exists and one is outside the scope. Undo: move them to a `conftest.py` in a later task.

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
