# walking-skeleton

> [!SUCCESS] Agreed
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

<!-- To pause this task, add a line here that starts with "On hold:" and gives
     the reason. task-list.sh then reports it as on-hold. Delete the line to
     resume. -->

On hold: split into 2026-11-03-backend-app-info, 2026-11-03-frontend-app-info, 2026-11-03-frontend-typed-query, 2026-11-03-operations-commands

<!-- A task that must wait for other task summaries has one line:
     Blocked by: <task-name>, <task-name>
     task-list.sh keeps it blocked until every named task has summary.md.
     Keep this as text when syncing to Plane. -->

<!-- A task started from a bug in Plane has a line here that starts with
     "Source:" and gives the identifier, such as AIPER-12. Write it as a line
     of its own with nothing after the identifier, because intake-check.sh
     finds the task by that whole line. -->

## What the client asked for

walking skeleton: apps/frontend Next.js and apps/backend FastAPI run together with Docker Compose

## What this actually means

The first half of Step 1.5 in `AI-Food-Recommendation-Engineering-Playbook.md`. One `docker compose up` from a clean clone starts a Next.js frontend, a FastAPI backend that serves Strawberry GraphQL, and a Postgres database. The frontend page shows one value that the backend reads from the database, and the request passes through every backend layer in `knowledge-base/ARCHITECTURE.md`: resolver, service, repository. The value is a schema version stored in a technical table `app_meta`, which is not part of the product data model. The task also sets up the toolchain that later tasks need: strict TypeScript, linters, type checkers, GraphQL code generation, and one test on each side. CI and deploy are later tasks.

## Acceptance criteria

- [ ] From a clean clone, `cp .env.example .env` followed by `docker compose up` starts three services, frontend, backend, and database, with no other command.
- [ ] The backend container applies pending Alembic migrations before it serves requests, so a fresh database has the `app_meta` table with a `schema_version` row.
- [ ] `http://localhost:3000` shows the `schema_version` value from `app_meta`.
- [ ] A POST to `http://localhost:8000/graphql` with the query `{ appInfo { schemaVersion } }` returns that same value.
- [ ] The default ports are 3000 for the frontend, 8000 for the backend, and 5432 for Postgres. Each one changes through a variable in `.env`, and `.env.example` lists every variable.
- [ ] After `docker compose down` and `docker compose up`, a value changed by hand in `app_meta` is still there, because Postgres keeps its data in a named volume.
- [ ] Saving a change to a file under `apps/frontend/` or `apps/backend/app/` changes the running app without restarting any container.
- [ ] When the backend cannot reach the database, the `appInfo` query returns an entry in `errors` with a code in `errors[].extensions.code` and no raw exception text, and the page shows an error message in place of the value.
- [ ] The `appInfo` resolver calls a service and holds no business logic, and only the repository opens a database session.
- [ ] TypeScript runs in strict mode. The ESLint, Prettier, Ruff, and mypy checks all pass on the code this task adds.
- [ ] The frontend's type for `appInfo` comes from GraphQL Code Generator, and the page fetches it through TanStack Query.
- [ ] One Pytest test of the `appInfo` query and one Vitest test of the page both pass.
- [ ] `apps/frontend/.nvmrc` pins Node 22, `apps/backend/.python-version` pins Python 3.12, and the Postgres image tag pins a major version. npm writes `package-lock.json`, and uv writes `uv.lock`.
- [ ] `knowledge-base/operations/commands.md` and `knowledge-base/operations/setup.md` name the real commands to start the app, run each test suite, and run each lint check.

## Out of scope

- CI with GitHub Actions
- Deploy to Vercel or Render, and a production Dockerfile
- Supabase Auth and any login
- The product data model of restaurants, dishes, and prices
- The Excel import script
- The user profile
- OpenAI and every AI provider call
- Playwright end-to-end tests
- shadcn/ui and design tokens, because Step 2 of the playbook is not done
- Redis

## Open questions

- Does a Supabase project exist yet, and which Postgres major version does it run? The Postgres image matches it, or uses 17 when no project exists. The project owner knows.

## Questions asked

- Who asked, and what problem are they solving? The project owner, to learn. Source: Q26 in `/b-knowledge`, shown before the rounds.
- Stack? Next.js with TypeScript, FastAPI with Strawberry, a local Postgres container. Source: the playbook's Stack section, `knowledge-base/decisions/2026-11-03-use-graphql.md`, `knowledge-base/operations/setup.md`, shown before the rounds.
- Folders? `apps/frontend/`, `apps/backend/app/graphql/`, `apps/backend/app/services/`, `apps/backend/app/repositories/`, `apps/backend/alembic/versions/`. Source: `knowledge-base/ARCHITECTURE.md`, shown before the rounds.
- Test tools? Pytest, Vitest with Testing Library. Source: `knowledge-base/TESTING.md`, shown before the rounds.
- Q1, scope compared with Step 1.5? The frontend calls GraphQL, GraphQL reads Postgres through the repository, all inside Docker Compose. CI and deploy are separate later tasks.
- Q2, what counts as done? A clean clone, `.env.example` copied to `.env`, and `docker compose up` start all three services with no other command. Port 3000 shows the value read through GraphQL, port 8000 at `/graphql` answers the query. Ports default to 3000, 8000, and 5432 and change through `.env`. Postgres data survives a restart in a named volume.
- Q3, which table and query? Alembic with one migration that creates the technical table `app_meta` (`key`, `value`) and seeds a `schema_version` row. The query `appInfo { schemaVersion }` reads it through the repository, and the page shows it.
- Q4, how does Compose run? Development mode, with source mounted into the containers, the Next.js dev server, and `uvicorn --reload`. The production Dockerfile for Render belongs to the deploy task.
- Q5, which toolchain? Strict TypeScript, ESLint and Prettier, Ruff and mypy, GraphQL Code Generator for `appInfo` called through TanStack Query, one Pytest test and one Vitest test. `operations/commands.md` and `operations/setup.md` get the real commands afterwards.
- Q6, versions and package managers? Node 22 LTS with npm, Python 3.12 with uv, Postgres at the Supabase project's major version or 17 when none exists, pinned in `.nvmrc`, `.python-version`, and the image tag.
- Q7, out of scope? CI, deploy, Supabase Auth, the restaurant, dish, and price model, the Excel import, the profile, OpenAI, Playwright, shadcn/ui and design tokens, Redis.
- Q8, deadline or constraint? No deadline. At most 1 to 2 new technologies per phase, and this task brings Docker Compose and GraphQL with Strawberry.

## Recorded rules checked

- None: `knowledge-base/` has no `domain/` page yet.
- `knowledge-base/decisions/2026-11-03-use-graphql.md`: the app API is GraphQL served by Strawberry on FastAPI. The request agrees with it.
- `knowledge-base/ARCHITECTURE.md`: a resolver holds no business logic, only the repository touches the database, and the schema changes only through an Alembic migration. The request agrees with all three.
- `knowledge-base/GLOSSARY.md`: no word in the request is used differently from its entries.
