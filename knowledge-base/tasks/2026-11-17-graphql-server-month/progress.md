# Progress on graphql-server-month

> [!NOTE] In progress
> Created `2026-11-17` · Updated `2026-11-17` · Started at `7aa77e7ebc7f2c5e9a609dab3f85c4271ebb192e`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write four tests in `apps/backend/tests/test_server_month.py`: name-set, before-or-after, unreachable database, sub-selection. Run them on the base and record that first run. First run on the base: `3 failed, 1 passed`. The name-set, before-or-after, and unreachable database tests failed with `Cannot query field 'serverMonth' on type 'Query'`. The sub-selection test passed already, as the plan expected.
- [x] 2. Add `MONTH_NAMES` and the `server_month` field in `apps/backend/app/graphql/schema.py`. Watch all four tests pass.
- [x] 3. Run the full backend suite. It passes with 34 tests.
- [x] 4. Run `ruff check`, `ruff format --check`, and `mypy app` in the backend container. All three pass.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->
- `README.md`: added to the scope after the fact. the user asked for one README.md line about the serverMonth field and the repo had no README.md at the root

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

- Added the heading `# AI food recommendation` above the README line, because `final-check.sh` fails MD041 on a file with no top-level heading. The title comes from the repository folder name. To undo, delete the heading line and the file fails that check again.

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

- simplify fixed nothing. It skipped these candidates:
  - Replace `MONTH_NAMES` with `calendar.month_name` or `strftime("%B")`: both follow the process locale, so the name may stop being English. `WEEKDAY_NAMES` is a fixed tuple for the same reason.
  - Import `MONTH_NAMES` into the test in place of `EXPECTED_NAMES`: the test would compare the code with itself. `test_server_weekday.py` keeps its own tuple too.
  - Move the `client` and `unreachable_database` fixtures and `UNREACHABLE_URL` into a `conftest.py`: the plan puts a `conftest.py` outside the scope.
- simplify did not rerun the backend checks, because it made no fix. The results under items 3 and 4 stand.

## Blocked on
<!-- Questions waiting on the user or the client. -->
