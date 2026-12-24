# Progress on importer-database-down

> [!SUCCESS] Complete
> Created `2026-12-24` · Updated `2026-12-24` · Started at `a4d6a717d26bf12607fd24ab531b51297a935e24`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. An import that cannot connect prints `database unavailable: check that it is running and that DATABASE_URL is correct` to stderr and returns 3. Change `test_an_import_without_a_usable_database_fails` to expect it for a stopped database, a wrong password, and a missing database, and to find no host, port, database name, user, or password in the line. Add `is_unavailable` to `app/db.py`, true when the error has no SQLSTATE, and one `try` around both connections in `main()`. Beside it, a guard test that an invalid file still exits 1 with the database down, and the unchanged lock and older-schema tests (AC1, AC2, AC3, AC5, AC6)
- [x] 2. An import that loses the database midway ends the same way and changes no row. The new test ends the import's own session during the read and during the write, and closes the scratch database to connections between the two. The two cases that end the session fail until `is_unavailable` also accepts an invalidated connection (AC4)
- [x] 3. List exit codes 0, 1, 2, and 3 beside the import command in `wiki/operations/commands.md`, and correct the sentence on the import script in `wiki/CONVENTIONS.md` (AC1). No test: documentation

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

- The first test compares stderr with the whole agreed line, so any address part added to it fails. No separate check for each part exists, because a port such as `1` or a user name could match by accident. Undo: add those checks to the test
- The exit code table also says that wrong arguments end with 2, because argparse already does that. Undo: remove the words from `wiki/operations/commands.md`
- Fix round 1 catches `DBAPIError` in `main()` where the plan names `OperationalError`, because a pooler can report a lost database as an `InternalError`. A lost connection returns 3 for any error class, and an error without a SQLSTATE returns 3 only as an `OperationalError`. Undo: catch `OperationalError` again and remove `test_an_import_whose_pooler_loses_the_database_writes_nothing`
- The write case of the second test ends the session after one full pass of `write_catalog` and before its commit, then writes again, so the test proves that rows already sent are rolled back. Undo: end the session before the first write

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

- simplify skipped: 24 lines

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
