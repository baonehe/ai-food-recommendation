# Progress on 2026-11-05-graphql-health-field

> [!SUCCESS] Complete
> Created `2026-11-05` · Updated `2026-11-05` · Started at `17c87170c68056c01a48e2ac81c9b98b7716d864`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write three tests in `apps/backend/tests/test_health.py`, one for each of the first three acceptance criteria. Run them on the base. The tests for criteria 1 and 2 fail with `Cannot query field 'health' on type 'Query'`. The test for criterion 3 passes already, because the base answers `{ health { x } }` with `data` null and `BAD_REQUEST` for the unknown field. That was measured on 2026-11-05.
- [x] 2. Add the `health` field to `Query` in `apps/backend/app/graphql/schema.py`, and watch all three tests pass.
- [x] 3. Run the full backend suite. It passes with 12 tests: the 9 in `test_app_info.py`, which cover criterion 4, and the 3 new ones.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

- Item 1 first run on the base: `test_health_returns_ok` and `test_health_returns_ok_when_the_database_refuses_connections` failed with `Cannot query field 'health' on type 'Query'`. `test_health_with_a_sub_selection_reports_bad_request` passed on its first run, as plan.md predicts, because the base answers an unknown field with `data` null and `BAD_REQUEST`. The test is kept as the requirement states it and does not assert the message text.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

## Blocked on
<!-- Questions waiting on the user or the client. -->
