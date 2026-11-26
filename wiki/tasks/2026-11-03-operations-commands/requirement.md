# operations-commands

> [!SUCCESS] Agreed
> Created `2026-11-03` · Updated `2026-11-11` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

Blocked by: 2026-11-03-frontend-typed-query

## What the client asked for

walking skeleton: apps/frontend Next.js and apps/backend FastAPI run together with Docker Compose

This is slice 4 of 4 of `2026-11-03-walking-skeleton`.

## What this actually means

A developer can create a new migration, and the knowledge base names the real commands the first three slices created, so baoOS runs the right lint check and test suite.

## Acceptance criteria

- [x] `docker compose exec backend uv run alembic revision -m "<message>"` creates a new file in `apps/backend/alembic/versions/`. · Evidence: the command with message `probe operations commands` wrote `apps/backend/alembic/versions/6f7e11fff408_probe_operations_commands.py`, then that file was deleted
- [x] `knowledge-base/operations/commands.md` names the commands to start the app, run each full suite and a single test, apply pending migrations, create a migration, and run each lint check and auto-fix. No line under a command heading says `none yet`. · Evidence: the page names `docker compose up`, both suites, both single tests, `alembic upgrade head`, `alembic revision`, and each lint and auto-fix command. `grep` finds `None yet` only in the production prose
- [x] The `check:` line in `commands.md` finishes within a minute from the project root. · Evidence: that line exited 0 in 3.43 seconds on 2026-11-11 with the containers up
- [x] `knowledge-base/operations/setup.md` names the files that pin the versions, the steps from a clean clone, and one command with its expected output that proves setup worked. · Evidence: the page points at `apps/frontend/.nvmrc`, `apps/backend/.python-version`, `docker-compose.yml`, and the two lockfiles, lists `cp .env.example .env` and `docker compose up`, and the curl command printed `{"data":{"appInfo":{"schemaVersion":"1"}}}`

## Out of scope

- A production build command, which belongs to the deploy task. `commands.md` keeps `none yet` under that heading's prose, with `command: none` on its command line.
- Everything listed under Out of scope in `2026-11-03-walking-skeleton`

## Open questions

## Questions asked

- Q1 to Q8 of `2026-11-03-walking-skeleton`, with the answers recorded there. Source: `knowledge-base/tasks/2026-11-03-walking-skeleton/requirement.md`.
- How should the 48-file task split? Answer pending in the `/b-tickets` approval.

## Recorded rules checked

- None: `knowledge-base/` has no `domain/` page yet.
- `knowledge-base/README.md`: a page points at the file that says a fact and does not copy it. The setup page points at `.nvmrc`, `.python-version`, and `docker-compose.yml` for versions.
