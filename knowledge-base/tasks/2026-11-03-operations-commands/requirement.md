# operations-commands

> [!SUCCESS] Agreed
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature`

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

- [ ] `docker compose exec backend uv run alembic revision -m "<message>"` creates a new file in `apps/backend/alembic/versions/`.
- [ ] `knowledge-base/operations/commands.md` names the commands to start the app, run each full suite and a single test, apply pending migrations, create a migration, and run each lint check and auto-fix. No line under a command heading says `none yet`.
- [ ] The `check:` line in `commands.md` finishes within a minute from the project root.
- [ ] `knowledge-base/operations/setup.md` names the files that pin the versions, the steps from a clean clone, and one command with its expected output that proves setup worked.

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
