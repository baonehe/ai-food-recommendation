# Progress on importer-large-file

> [!SUCCESS] Complete
> Created `2026-12-25` · Updated `2026-12-25` · Started at `ba4f31fb3bc1eb6f980f9654e028aa59c9c46b3e`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. The number of parameters in a statement does not depend on the file. The new `test_a_larger_file_sends_no_larger_statement` records the parameters of each statement with a SQLAlchemy `before_cursor_execute` listener. It compares the largest count for one restaurant with one dish against one restaurant with 50 dishes, and against 50 restaurants with no dish, and fails today on both. Add the private helper `_not_among(column, ids)` to `catalog.py`, which returns `column != all_(literal(ids, ARRAY(BigInteger)))`, and use it in both hide statements. The unchanged `test_rows_missing_from_a_new_import_are_hidden_and_come_back` guards the hiding (AC1, AC2, AC3)
- [x] 2. A query the client library refuses is not an unavailable database. The new `test_an_import_whose_query_is_refused_is_not_an_unavailable_database` wraps `write_catalog` to send a query with 65,536 parameters after the real write, and expects the `OperationalError` to leave `main()`, no `database unavailable` in stderr, and the stored rows unchanged. It fails today, because `main()` returns 3. In `is_unavailable`, a missing SQLSTATE counts only when `error.statement is None`. The check for a missing SQLSTATE stays, since an error during the commit has no statement either. The unchanged tests for a stopped, refused, lost, and pooled database guard exit code 3 (AC4, AC5)
- [x] 3. Record in `wiki/CONVENTIONS.md`, under what a reviewer rejects, that a list whose length depends on the data goes to a SQL statement as one array parameter, never one parameter per item, and name the limit of 65,535 (AC2). No test: documentation

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- The test of item 1 runs as two cases, 50 dishes and 50 restaurants, so each hide statement fails on its own. Undo by merging the two parameter sets into one test body.
- The test of item 1 checks that the larger file sends no more parameters than the smallest one, where AC2 says the same number. A smaller count cannot stop an import. Undo by replacing `<=` with `==`.
- The array parameter follows `all_(literal(...))` from the docstring of `sqlalchemy.all_` in the installed version 2.1.6, read in the `backend` container. The online documentation was not opened.
- `wiki/CONVENTIONS.md` names the root cause report as the source of the new rule, because its Source line named only the playbook. Undo by removing that sentence.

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

- simplify skipped: 13 lines

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
