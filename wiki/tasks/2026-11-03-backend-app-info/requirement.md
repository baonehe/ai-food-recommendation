# backend-app-info

> [!SUCCESS] Agreed
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

## What the client asked for

walking skeleton: apps/frontend Next.js and apps/backend FastAPI run together with Docker Compose

This is slice 1 of 4 of `2026-11-03-walking-skeleton`.

## What this actually means

`docker compose up` starts Postgres and a FastAPI backend that serves Strawberry GraphQL. The backend applies its Alembic migration on start, and the `appInfo` query reads the `schema_version` row of `app_meta` through the resolver, service, and repository layers. The backend's Ruff, mypy, and Pytest setup lands here too.

## Acceptance criteria

- [ ] From a clean clone, `cp .env.example .env` followed by `docker compose up` starts the `db` and `backend` services with no other command.
- [ ] The backend container applies pending Alembic migrations before it serves requests, so a fresh database has the `app_meta` table with a `schema_version` row.
- [ ] A POST to `http://localhost:8000/graphql` with the query `{ appInfo { schemaVersion } }` returns the `schema_version` value.
- [ ] The backend port defaults to 8000 and Postgres to 5432. Each one changes through a variable in `.env`, and `.env.example` lists every variable.
- [ ] After `docker compose down` and `docker compose up`, a value changed by hand in `app_meta` is still there, because Postgres keeps its data in a named volume.
- [ ] Saving a change to a file under `apps/backend/app/` changes the running backend without restarting its container.
- [ ] When the backend cannot reach the database, the `appInfo` query returns an entry in `errors` with `extensions.code` set to `DATABASE_UNAVAILABLE` and no raw exception text.
- [ ] The backend allows cross-origin requests from the origin in `FRONTEND_ORIGIN`, which defaults to `http://localhost:3000`, and from no other origin.
- [ ] The `appInfo` resolver calls a service and holds no business logic, and only the repository opens a database session.
- [ ] `uv run ruff check`, `uv run ruff format --check`, and `uv run mypy app` pass in `apps/backend/`.
- [ ] `apps/backend/tests/test_app_info.py` passes, with a success case and a database-unreachable case.
- [ ] `apps/backend/.python-version` pins Python 3.12, uv writes `uv.lock`, and the Postgres image tag pins a major version.

## Out of scope

- The frontend, which is `2026-11-03-frontend-app-info`
- The `alembic revision` template and the operations pages, which are `2026-11-03-operations-commands`
- Everything listed under Out of scope in `2026-11-03-walking-skeleton`

## Open questions

- Does a Supabase project exist yet, and which Postgres major version does it run? The image uses 17 when no project exists. The project owner knows.

## Questions asked

- Q1 to Q8 of `2026-11-03-walking-skeleton`, with the answers recorded there. Source: `knowledge-base/tasks/2026-11-03-walking-skeleton/requirement.md`.
- How should the 48-file task split? Answer pending in the `/b-tickets` approval.

## Recorded rules checked

- None: `knowledge-base/` has no `domain/` page yet.
- `knowledge-base/ARCHITECTURE.md`: a resolver holds no business logic, only the repository touches the database, and the schema changes only through an Alembic migration. This slice follows all three.
- `knowledge-base/CONVENTIONS.md`: an error reaches the client as an entry in `errors` with a code in `extensions.code`. This slice follows it.
