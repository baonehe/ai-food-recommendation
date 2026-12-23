# Lesson learned from database-reachability-query

> [!QUOTE] Recorded
> Created `2026-12-22` · Updated `2026-12-22`

<!-- `baozi task-advance` writes the status line from state.yml. This artifact
     ends the task and is not revisited. Set Updated only if you come back and
     correct it. -->

> [!SUMMARY]
> A deadline that only stops waiting does not stop the work. The first plan was approved with this written as an unchecked risk, and the review reproduced it as the one blocking finding. The check has not run against Supabase, Render, or TLS.

## What I did not know at the start

- `wait_for` around a thread ends the wait and leaves the thread running. After a proxy stopped answering on 4 pooled connections, `databaseReachable` was still `false` 30 seconds later, while the database answered on a new connection (`review.md`, 🔴, raised in round 1).
- No timeout in `apps/backend/app/db.py` ends a read on a connection that stays open and gets no reply, although that file sets a connect, a TCP, and a statement timeout (`review.md`, 🔴).
- Cancelling a `psycopg` async query goes through the library's own cancel path, and the task could need up to 10 more seconds to clean up. Closing the socket under it ends the task at once (`plan.md`, Options considered and Risks).
- The cleanup can fail too. When `disconnect` raised `OSError`, the slot was freed while the check might still hold its connection (`review.md`, 🟡, raised and fixed in round 2).
- A connection opened outside the engine does not inherit its `connect_args`. The check's connection has no `statement_timeout`, and that suggestion is still open (`review.md`, 🟢).

## What I would do differently

- Run a plan reviewer's reproduction before the plan is approved when it contradicts a criterion. `plan.v1.md` recorded the thread still alive after 60 seconds as "chưa được chạy lại" and the lasting `false` as "chưa kiểm chứng". The review then reproduced the lasting `false`, and the plan was rewritten.
- Write the stalled-connection test first. The first plan's Test seams said its silent listener could not catch a database that hangs in the middle of a query, which is where the defect was.
- Assert recovery as well as failure. "Returns `false` in time" can pass while every worker is stuck. "Returns `true` again after the proxy resumes" cannot.

## The technique this task used
<!-- Name it. A technique with no name cannot be looked up or reused. -->

A deadline that ends its own I/O: on expiry, shut down the connection's socket through a duplicate file descriptor, wait for the task to finish, then release its slot. A semaphore keeps at most 4 checks running on each event loop.

- `run_check` and `stop` in `apps/backend/app/services/database_status.py`
- `disconnect` in `apps/backend/app/repositories/database.py`

Fault injection proves it: `StallingProxy` in `apps/backend/tests/test_database_reachable.py` forwards to the real Postgres and stops when it sees `select 1`, on both asyncio and uvloop.

## Findings by domain
<!-- Copy the Markdown table review-counts.sh prints, one row per reviewed
     domain with its count of 🔴, false positives left out. Use no hard tabs.
     A domain with 0 is recorded deliberately. It is evidence the
     domain was reviewed and came back clean. -->
<!-- growth:begin -->
| Domain | Blocking |
| --- | --- |
| code-review | 1 |
| spec | 0 |
| standards | 0 |
<!-- growth:end -->

## Navigation signals
<!-- Copy the lines signal-recurrence.sh --markdown prints,
     unchanged, or write None. A later /baozi-learn counts a signal as
     recurring by matching these lines exactly. -->

- `repeated-call · Bash · baozi git-host find . test/todo-pass`
- `repeated-call · Bash · cat /home/baotdg/source/workspace/workspace-orchesration/plugins/baozi/rules/components.md /home/baotdg/source/workspace/workspace-orchesration/plugins/baozi/rules/markdown.md /hom`
- `repeated-call · Bash · docker compose exec -T backend uv run pytest tests/test_database_reachable.py -q -p no:cacheprovider 2>&1 | tail -15; docker compose exec -T backend uv run ruff check --no-cache ap`
- `repeated-call · Bash · docker compose exec -T backend uv run python -c "import inspect; from psycopg import waiting; print(inspect.getsource(waiting.wait_conn_async))"; docker compose exec -T backend uv`
- `repeated-call · Bash · git diff HEAD`
- `repeated-call · Bash · orca-ide orchestration check --terminal term_52fd0e3c-9e08-4879-a810-08951754d7ed`
- `repeated-call · Bash · orca-ide orchestration check --terminal term_d8a806b0-4121-407a-8684-21bbd81c991a`
- `repeated-read · <external>/asking.md`
- `repeated-read · <external>/axes.md`
- `repeated-read · <external>/blast-radius.md`
- `repeated-read · <external>/bo1rob9ys.output`
- `repeated-read · <external>/brief.md`
- `repeated-read · <external>/code-smells.md`
- `repeated-read · <external>/components.md`
- `repeated-read · <external>/delta.md`
- `repeated-read · <external>/expected-load.md`
- `repeated-read · <external>/explore-handoff.md`
- `repeated-read · <external>/fresh-paraphrase.md`
- `repeated-read · <external>/live.md`
- `repeated-read · <external>/markdown.md`
- `repeated-read · <external>/mechanism-first.md`
- `repeated-read · <external>/outcome-after-merge.md`
- `repeated-read · <external>/plan-critique-prompt.md`
- `repeated-read · <external>/plan-fields.md`
- `repeated-read · <external>/request.md`
- `repeated-read · <external>/review-format.md`
- `repeated-read · <external>/review-sources.md`
- `repeated-read · <external>/rollout.md`
- `repeated-read · <external>/targets.md`
- `repeated-read · <external>/task-interview.md`
- `repeated-read · <external>/writing.md`
- `repeated-read · apps/backend/app/graphql/schema.py`
- `repeated-read · apps/backend/app/main.py`
- `repeated-read · apps/backend/app/repositories/database.py`
- `repeated-read · apps/backend/app/services/database_status.py`
- `repeated-read · apps/backend/tests/test_database_reachable.py`
- `repeated-read · apps/frontend/package.json`
- `repeated-read · apps/frontend/src/app/database-status-footer.test.tsx`
- `repeated-read · apps/frontend/src/app/database-status-footer.tsx`
- `repeated-read · apps/frontend/src/app/layout.test.tsx`
- `repeated-read · apps/frontend/src/app/layout.tsx`
- `repeated-read · apps/frontend/src/app/page.test.tsx`
- `repeated-read · apps/frontend/src/app/page.tsx`
- `repeated-read · apps/frontend/src/app/providers.tsx`
- `repeated-read · apps/frontend/src/lib/graphql-client.ts`
- `repeated-read · docker-compose.yml`
- `repeated-read · docs/architecture/frontend.md`
- `repeated-read · wiki/ARCHITECTURE.md`
- `repeated-read · wiki/CONVENTIONS.md`
- `repeated-read · wiki/SCOPE.md`
- `repeated-read · wiki/TESTING.md`
- `repeated-read · wiki/decisions/2026-12-18-structure-the-frontend-with-feature-sliced-design.md`
- `repeated-read · wiki/operations/commands.md`
- `repeated-read · wiki/specs/health-status.md`
- `repeated-read · wiki/tasks/2026-12-22-database-reachability-query/plan.md`
- `repeated-read · wiki/tasks/2026-12-22-database-reachability-query/progress.md`
- `repeated-read · wiki/tasks/2026-12-22-database-reachability-query/requirement.md`
- `repeated-read · wiki/tasks/2026-12-22-database-reachability-query/review.md`
- `repeated-read · wiki/tasks/2026-12-22-database-reachability-query/test-report.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/lesson-learned.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/plan.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/requirement.md`
- `repeated-read · wiki/tasks/2026-12-22-database-status-footer/review.md`

## Outcome after merge
<!-- Only when summary.md has an After merge section with content, and the
     summary is Merged. One of: turned on for everyone, the flag was removed,
     or rolled back, with the date and what was seen. /baozi-learn asks once.
     When the flag is on for everyone, add the follow-up task that removes it. -->

Not applicable. The change is merged into `dev` and not into `main`, and the summary is still a draft. The checks under **After merge** in `summary.md` are still to do after the deploy.

## Reusable standard?
<!-- If yes, the /baozi-wiki command that would record it. -->

Yes, two:

- `/baozi-wiki conventions`: a deadline on outside I/O closes the connection or socket it waits on, and a timeout around a thread does not count as one
- `/baozi-wiki testing`: a check with a deadline is tested through a peer that accepts the connection and then stops replying, and the test asserts recovery

The blocking finding is the second of its kind. In `2026-11-03-backend-app-info`, whose folder `ed8d8c1` removed and git history still holds, the review blocked on `db.py` having no limit for a query on a half-open connection.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

- [Requirement](requirement.md)
- [Plan](plan.md)
- [First plan](plan.v1.md)
- [Review](review.md)
- [Summary](summary.md)
- [Lesson of the footer slice](../2026-12-22-database-status-footer/lesson-learned.md)
