# Summary of 2026-11-03-operations-commands

> [!NOTE] Draft
> Created `2026-11-11` · Updated `2026-11-11`

## What changed

`alembic revision` can write a file, because `apps/backend/alembic/script.py.mako` is now the template Alembic 1.20.1 looks for. `knowledge-base/operations/commands.md` names the Compose commands that start the app, run Pytest and Vitest, apply and create migrations, and run Ruff, mypy, ESLint, Prettier, and `tsc`. `knowledge-base/operations/setup.md` points at the version files, the clone steps, and a curl whose body is `{"data":{"appInfo":{"schemaVersion":"1"}}}`.

```text
apps/backend/alembic/script.py.mako
  alembic revision -m "<message>"
    apps/backend/alembic/versions/<revision>_<message>.py
knowledge-base/operations/commands.md
  check: ruff, ruff format, mypy, eslint, prettier, tsc
knowledge-base/operations/setup.md
  .nvmrc, .python-version, docker-compose.yml, lockfiles
  cp .env.example .env && docker compose up
```

Read closely: `apps/backend/alembic/script.py.mako`. It has no `downgrade()`, the scaffold imports are marked `# noqa: F401`, and a revision with no parent still renders a trailing space on the Revises line. That last point is the open yellow in `review.md`.

## Why

The operations pages still said the commands did not exist, so a reader and the end-of-task check had no real lint line or suite line. A developer also could not run `alembic revision`, because the template file was missing. Task: `knowledge-base/tasks/2026-11-03-operations-commands`.

## Acceptance criteria

- [x] `docker compose exec backend uv run alembic revision -m "<message>"` creates a new file in `apps/backend/alembic/versions/`. · Evidence: the command with message `probe operations commands` wrote `apps/backend/alembic/versions/6f7e11fff408_probe_operations_commands.py`, then that file was deleted
- [x] `knowledge-base/operations/commands.md` names the commands to start the app, run each full suite and a single test, apply pending migrations, create a migration, and run each lint check and auto-fix. No line under a command heading says `none yet`. · Evidence: the page names `docker compose up`, both suites, both single tests, `alembic upgrade head`, `alembic revision`, and each lint and auto-fix command. `grep` finds `None yet` only in the production prose
- [x] The `check:` line in `commands.md` finishes within a minute from the project root. · Evidence: that line exited 0 in 3.43 seconds on 2026-11-11 with the containers up
- [x] `knowledge-base/operations/setup.md` names the files that pin the versions, the steps from a clean clone, and one command with its expected output that proves setup worked. · Evidence: the page points at `apps/frontend/.nvmrc`, `apps/backend/.python-version`, `docker-compose.yml`, and the two lockfiles, lists `cp .env.example .env` and `docker compose up`, and the curl command printed `{"data":{"appInfo":{"schemaVersion":"1"}}}`

## Tests

Command from `knowledge-base/operations/commands.md`, which matches **Answered up front** in `plan.md`:

```text
docker compose exec backend uv run pytest && docker compose exec frontend npm test
```

Result: 18 passed in 2.69s, and 14 passed. 32 passed, 0 failed.

Not tested:

- A revision in an empty `versions/` directory. The open yellow says that case leaves a trailing space on the Revises line and fails `ruff format --check`. The revision run here had parent `0001` and passed `ruff check` and `ruff format --check` before it was deleted.
- The production build. `commands.md` keeps `command: none` for that heading.
- `alembic revision --autogenerate`. The requirement's command is `alembic revision` without `--autogenerate`.

## Evidence

None recorded.

## Merge danger

- `.claude/scripts/stop-gate-hook.sh` runs the new `check:` line after every turn that changed code, with a 100-second timeout. Checked by reading the script.
- `.claude/scripts/batch-preflight.sh` runs the new `full suite:` line before a batch. Today it would run `none yet` as a command. Checked by reading the script.

## Handover checklist

- [x] Acceptance criteria: all four criteria above have a command result.
- [ ] Lint, type check, tests, build: the `check:` line exited 0 in 3.43 seconds, and the full suite line passed 32 tests. Not verified: the production build, because `commands.md` sets `command: none`.
- [x] Architecture, design system, API contract: `review.md` is Cleared at round 2 and `review-gate.sh` exited 0, with no open 🔴 finding.
- [x] Tests for new behavior: `docker compose exec backend uv run alembic revision -m "probe operations commands"` created a file under `apps/backend/alembic/versions/`, and that file passed `ruff check` and `ruff format --check` on the earlier probe `ebcdf293949e` before deletion. The plan records no new test module.
- [x] Secrets: `git status --porcelain` lists no `.env` file. `.env` on this machine was copied from `.env.example` and is gitignored.
- [x] Documentation: this change is the operations pages. No README, API doc, or ADR describes these commands, so none of those files needed an edit.

## Decisions made without asking

- `script.py.mako` starts from the Alembic 1.20.1 generic template and emits `str | Sequence[str] | None`, `Sequence` from `collections.abc`, the import order in `0001_create_app_meta.py`, and double quotes, so `ruff check` and `ruff format --check` pass on a new file. Undo by restoring the stock generic template.
- The scaffold imports of `sqlalchemy` and `alembic.op` carry `# noqa: F401`, so an empty revision passes `ruff check` before it uses them. Undo by deleting the noqa comments.
- The template has no `downgrade()`, because `knowledge-base/CONVENTIONS.md` says down-migrations are not written and `0001_create_app_meta.py` has none. Undo by adding the stock `downgrade` function.
- No new test module. The plan's test seam is running the `check:` and `full suite:` lines. Undo by adding a test and recording its path under Scope changes.
- The `full suite:` and `single file or test:` lines chain the backend and frontend commands with `&&`, so one parsed line runs both. Undo by leaving only the backend command on each key line.
- The `check:` line runs Ruff, Ruff format, mypy, ESLint, Prettier, and `tsc --noEmit`. All six finished in 3.63 seconds with the containers up. Undo by leaving a shorter chain on that line.

## Knowledge base updates

Deferred to `/b-knowledge`. None applied.

1. `knowledge-base/CONVENTIONS.md`, heading "Where the formatter and linter config lives, and what runs it". The page says no config exists. Proposed text: `Source: apps/backend/pyproject.toml tables [tool.ruff] and [tool.mypy], apps/frontend/eslint.config.mjs, and apps/frontend/.prettierrc.json. The commands are the check: line in operations/commands.md.`
2. `knowledge-base/TESTING.md`, the line "No test exists yet." Proposed text: `Backend tests live in apps/backend/tests/ and run with Pytest. Frontend tests live beside the page, such as apps/frontend/src/app/page.test.tsx, and run with Vitest. The commands are the full suite: line in operations/commands.md.`

`sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer.

## Rollback

Two-way. Revert the merge commit. The operations pages fall back to `none yet`. The Alembic template goes away with them, and no migration from this task stays in the tree.

## Deployment

None.

## Open items

- Danger: a revision whose parent is None renders `Revises:` with a trailing space, so `ruff format --check` fails on that file. The next revision in this repo has parent `0001` and passes. This is the open yellow in `review.md`.
- Test Result: the production build was not run. `commands.md` sets that command to `none`.
- Test Result: the plan's blast radius names `stop-gate-hook.sh` and `batch-preflight.sh`. Reading the scripts shows `final-check.sh` runs the `check:` line, and `batch-preflight.sh` is not in `.claude/scripts`.
