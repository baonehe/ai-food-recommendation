# Progress on graphql-server-year

> [!SUCCESS] Complete
> Created `2026-11-16` · Updated `2026-11-16` · Started at `7fd9aea6cda5146d43da2c9ba75fb164f0c65952`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write four tests in `apps/backend/tests/test_server_year.py`, one for each of the first four acceptance criteria: a type test, a before-or-after test, an unreachable database test, and a sub-selection test. Run them on the base and record that first run here.

First run on the base, 2026-11-16, `docker compose exec backend uv run pytest tests/test_server_year.py -v`: `3 failed, 1 passed in 0.65s`.

| Test | Result on the base | Reason |
| --- | --- | --- |
| `test_server_year_is_an_integer` | FAILED | `Cannot query field 'serverYear' on type 'Query'`, `data` null, code `BAD_REQUEST` |
| `test_server_year_lies_between_two_readings_of_the_utc_year` | FAILED | `data` is null, so `None["serverYear"]` raises `TypeError` after the same unknown-field error |
| `test_server_year_returns_when_the_database_refuses_connections` | FAILED | `Cannot query field 'serverYear' on type 'Query'` |
| `test_server_year_with_a_sub_selection_reports_bad_request` | PASSED | The base already answers `{ serverYear { x } }` with `data` null and `BAD_REQUEST` for the unknown field, as the plan predicted |
- [x] 2. Add the `server_year` field to `Query` in `apps/backend/app/graphql/schema.py`, after `server_weekday`. Watch all four tests pass. Result: `4 passed in 0.51s`.
- [x] 3. Run the full backend suite. It passes with 34 tests: the 30 that pass on the base and the 4 new ones. Result: `34 passed in 2.84s`.
- [x] 4. Run `ruff check`, `ruff format --check`, and `mypy app` from `knowledge-base/operations/commands.md`. All pass. Results: `All checks passed!`, `16 files already formatted`, `Success: no issues found in 6 source files`.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

- The simplify subagent reviewed the uncommitted diff of the two scope files, not `<base>..HEAD` with `<base>` = `8dd8bac`. The task is not committed, so that range holds only earlier tasks' commits and omits this change. Undo: run `simplify` with `8dd8bac..HEAD` after the commit.
- The simplify subagent changed nothing. It skipped the repeated `client` and `unreachable_database` fixtures, because a `conftest.py` is outside the scope.
- /baozi-review gave the code-review, spec, and standards sources the range `8dd8bac..HEAD` limited to the three paths `diff-scope.sh` printed under `apps/backend`. The range also holds a Baozi upgrade under `.claude/` and work logs under `knowledge-base/`, which are not this task's code. Undo: rerun /baozi-review and pass the whole range.
- /baozi-review left out of `review.md` the nine code-review findings on `.claude/` scripts and templates, because they are outside the task's diff scope and only a Baozi upgrade changes `.claude/`. The report to the user lists them to send upstream. It also dropped the standards finding that the sub-selection test repeats the one in `test_server_weekday.py`, because `requirement.md` line 38 chose that test for this file. Undo: add them to `review.md` by hand.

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
