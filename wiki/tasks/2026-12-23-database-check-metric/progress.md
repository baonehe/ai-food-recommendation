# Progress on database-check-metric

> [!SUCCESS] Complete
> Created `2026-12-23` · Updated `2026-12-23` · Started at `db216669ed6ae57e611d7ddcdd071f8d18d8381a`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. `databaseCheckFailures: DatabaseCheckFailures!` returns `count: Int!` and `since: String!` from `database_status.failures`, a `CheckFailures(since: datetime, count: int = 0)` created at import with `datetime.now(UTC)`. The resolver is a plain `def`, and `since` uses `isoformat()`. Tests: a new Uvicorn process with a stopped database answers 0 and a `since` between its launch and its first accepted request, two reads open no connection and return the same count with no `errors`, a wrong token gives the same reply, and the error for a misspelled field names the type `DatabaseCheckFailures` (AC1, AC4, AC5, AC6)
- [x] 2. Each check that returns `false` raises `failures.count` by 1, in the `except Exception` branch of `is_reachable`, beside the log line. Tests: three failures and one success with the same `since` throughout, 20 failures at once, both fields in one request, three aliases, a check that waits 8 seconds for a slot, and a restart whose stderr holds one line per failure. The existing test of the four failure classes also checks a rise of 1. A guard kept beside them: a check cancelled in the ping or while it waits for a slot adds nothing (AC2, AC3, AC7, AC8, AC9, AC10, AC11)
- [x] 3. `docs/technical-design.md` lists the field and its type in the schema block, describes it in the text on public fields, and names it as an exception in the `UNAUTHENTICATED` row. Test: a wording test for the three places (AC12)
- [x] 4. `docs/deploy.md` gets a section with the `curl` query, what resets the count, including Render stopping the idle service, that 0 can also mean no check ran, and the log search for `database.unreachable`. It also says that the class `TimeoutError` can come from a full queue of checks while the database is up, and that the project has not recorded how long Render keeps a log. Test: a wording test that reads only this section, for the query, the restart, the idle stop, and the search (AC13)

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

- The setup of `progress.md` was half done when this session started, with an empty breakdown. This session ran `baozi commit-scope start` and `baozi red-check init` again and copied the breakdown. Undo: none needed
- `test_a_check_that_waits_out_its_time_adds_one` gives the running loop a full semaphore, `Semaphore(0)`, where the plan says the test takes the four slots one by one. The check meets the same full queue. Undo: acquire the four slots in the test
- `docs/deploy.md` shows the query as a POST with a JSON body, so the reader sees the query as written. The page's older check uses an encoded GET. Undo: encode the query in the URL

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

- simplify skipped: 48 lines

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
