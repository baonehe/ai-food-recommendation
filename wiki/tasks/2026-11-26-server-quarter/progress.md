# Progress on server-quarter

> [!SUCCESS] Complete
> Created `2026-11-26` · Updated `2026-11-26` · Started at `2cfd21b8ebb510fd3bdb32578b45f3d8b9bf98c9`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

1. [x] Add `apps/backend/tests/test_server_quarter.py` with the four acceptance criteria, mirroring `test_server_weekday.py`, and see it fail.
2. [x] Add the `server_quarter` resolver returning `(datetime.now(UTC).month - 1) // 3 + 1`, and see the tests pass.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->
- `.github/workflows/ci.yml`: added to the scope after the fact. testbed run for CI_WATCH: a deliberately red CI step

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

- The sub-selection test passed before the resolver existed, because an unknown field also returns `BAD_REQUEST`. It stays as a guard that `serverQuarter` remains a scalar. Undo by deleting `test_server_quarter_with_a_sub_selection_reports_bad_request`.
- The range test checks `type(quarter) is int`, so a boolean or a float fails it. Undo by dropping that assert.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify fixed nothing. It skipped four fixes:
  - About ten test files repeat the `client` and `unreachable_database` fixtures and `UNREACHABLE_URL`, and the repo has no `tests/conftest.py`. Moving them there touches files outside this scope.
  - `utc_quarter()` in the test repeats the resolver's formula, so one wrong formula would pass both. `test_server_month.py` computes its expected value the same way.
  - A shared `_utc_now()` or `quarter_of(month)` helper for the date resolvers would refactor `server_year`, `server_month`, and `server_weekday`, which the plan does not cover.
  - `EXPECTED_QUARTERS` as `range(1, 5)` is no shorter, and the tuple matches `EXPECTED_NAMES` in the sibling test.

## Blocked on
<!-- Questions waiting on the user or the client. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
