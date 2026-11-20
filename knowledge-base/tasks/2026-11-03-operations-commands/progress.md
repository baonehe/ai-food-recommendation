# Progress on 2026-11-03-operations-commands

> [!SUCCESS] Complete
> Created `2026-11-11` · Updated `2026-11-11` · Started at `7b582024416b3f6319de20f9ac1e0a806ab15100`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Add `apps/backend/alembic/script.py.mako`, the template `alembic revision` needs, and run the revision command once to check it, then delete the test migration.
- [x] 2. Rewrite `knowledge-base/operations/commands.md` with the real commands, and time the `check:` command from the project root.
- [x] 3. Rewrite `knowledge-base/operations/setup.md` with the version files, the steps from a clean clone, and the proving command with its output.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

- `script.py.mako` starts from the Alembic 1.20.1 generic template and emits `str | Sequence[str] | None`, `Sequence` from `collections.abc`, the import order in `0001_create_app_meta.py`, and double quotes, so `ruff check` and `ruff format --check` pass on a new file. Undo by restoring the stock generic template.
- The scaffold imports of `sqlalchemy` and `alembic.op` carry `# noqa: F401`, so an empty revision passes `ruff check` before it uses them. Undo by deleting the noqa comments.
- The template has no `downgrade()`, because `knowledge-base/CONVENTIONS.md` says down-migrations are not written and `0001_create_app_meta.py` has none. Undo by adding the stock `downgrade` function.
- No new test module. The plan's test seam is running the `check:` and `full suite:` lines. Undo by adding a test and recording its path under Scope changes.
- The `full suite:` and `single file or test:` lines chain the backend and frontend commands with `&&`, so one parsed line runs both. Undo by leaving only the backend command on each key line.
- The `check:` line runs Ruff, Ruff format, mypy, ESLint, Prettier, and `tsc --noEmit`. All six finished in 3.63 seconds with the containers up. Undo by leaving a shorter chain on that line.
- A revision with no parent emits `Revises:` with no trailing space. The stock line always wrote a space after the colon. Undo by restoring `Revises: ${down_revision | comma,n}` for both cases.
- The backend container stays root. The venv volume and `/root/.cache/uv` are root-owned, so a host user cannot write them without moving those paths. Undo by setting `user` in `docker-compose.yml` after those paths are writable. The known issue is in `operations/commands.md` and `operations/setup.md`.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

- The first `docker compose up` on this machine exited the backend during `uv sync` and the frontend during `npm ci`. The Compose bridge had no iptables-legacy masquerade and no FORWARD accept, while the default bridge did. Adding those two legacy rules made `docker compose up` reach `{"data":{"appInfo":{"schemaVersion":"1"}}}`. Nothing in the repo changed for that.

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

- `knowledge-base/CONVENTIONS.md` said the repository had no formatter or linter config. The follow-up `/b-knowledge conventions` run pointed that heading at the config files and at `operations/commands.md`.
- `knowledge-base/TESTING.md` said no test exists. The follow-up `/b-knowledge testing` run named the Pytest and Vitest suites.

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- The plan used to name `stop-gate-hook.sh` and `batch-preflight.sh`. The follow-up points the blast radius at `final-check.sh`. `batch-preflight.sh` is not in `.claude/scripts`.
- A revision created with `docker compose exec` is owned by root. The follow-up documents that in the operations pages and leaves the container user unchanged.

## Blocked on
<!-- Questions waiting on the user or the client. -->
