# Plan for walking-skeleton

> [!NOTE] Draft
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature` · Requirement `3862227494 7712`

<!-- Status: Draft until the user approves it · Approved once they do ·
     Superseded when /b-plan renames this file to plan.vN.md and writes a new one.
     Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity.
     Requirement: what `plan-gate.sh --requirement-sum` printed for the
     requirement this plan answers. Once requirement.md changes, plan-gate.sh
     refuses the plan until /b-plan plans it again.
     Approved by: absent unless /b-task or /b-plan approved the plan without
     asking. It is `trusted` for a trivial or small plan at the trusted level,
     and `continuous` for a plan of a task a map approved for a continuous
     run links. plan-gate.sh refuses `trusted` unless autonomy-level.sh and
     task-size.sh agree, and `continuous` unless autonomy-level.sh and
     continuous-approval.sh agree.
     Checked against code: absent until /b-implement checks a plan 2 or
     more days old against the code. plan-age.sh counts it with Updated,
     the later date winning, and plan-gate.sh refuses a plan whose
     latest date is 2 or more days back. -->

## Options considered

The data shape comes first. The table `app_meta` has `key` as a text primary key and `value` as non-null text, and the migration seeds the row `schema_version`. The GraphQL type is `AppInfo { schemaVersion: String! }`, and the query is `appInfo: AppInfo!`.

### Option A: `migrate in the backend command`

The backend service in `docker-compose.yml` runs `alembic upgrade head`, then `uvicorn --reload`, as one command. Compose waits for the database health check before it starts the backend. The cost is that a failed migration stops the backend container, and the error shows only in its log.

### Option B: `migrate in the FastAPI lifespan`

The app runs the Alembic upgrade in its startup hook. The cost is that `uvicorn --reload` re-runs the migration on every code save, and the app code then depends on the migration tool, which later production workers would also run at the same time.

### Recommendation

Option A, because it keeps migrations out of the app code and runs them once per container start.

## Breakdown

1. Root files: `docker-compose.yml` with the services `frontend`, `backend`, and `db`, a named volume for Postgres data, a database health check, and every port taken from `.env`. Add `.env.example` with every variable, and a `.gitignore` that covers `.env`, `node_modules/`, `.venv/`, and `.next/`.
2. Backend project: `pyproject.toml` with FastAPI, Strawberry, SQLAlchemy, Alembic, and the Postgres driver, plus Ruff, mypy, and pytest settings. Add `uv.lock`, `.python-version` with 3.12, and a development `Dockerfile` that installs with uv.
3. Database: `alembic.ini`, `alembic/env.py` reading the database URL from settings, and migration `0001_create_app_meta.py`, which creates `app_meta` and seeds `schema_version`.
4. Backend layers: settings, engine and session, the `AppMeta` model, a repository function that reads one key, a service that returns the schema version, and the Strawberry schema with `appInfo` mounted at `/graphql`. A database error maps to an entry in `errors` with `extensions.code` set to `DATABASE_UNAVAILABLE`, and no exception text.
5. Backend tests: `conftest.py` against the Compose database, and `test_app_info.py` with a success case and a database-unreachable case.
6. Frontend project: `package.json` with Next.js, React, TanStack Query, GraphQL Code Generator, ESLint, Prettier, Vitest, and Testing Library. Add `package-lock.json`, `.nvmrc` with 22, strict `tsconfig.json`, `next.config.ts`, the ESLint and Prettier configs, `vitest.config.ts`, and a development `Dockerfile`.
7. Frontend code: `codegen.ts` reading the schema from the running backend, the `app-info.graphql` document, the generated `src/gql/graphql.ts`, a small fetch client, a TanStack Query provider, and `page.tsx`, which shows the schema version or an error message.
8. Frontend test: `page.test.tsx`, with one case that shows the value and one that shows the error message when the response has `errors`.
9. Run every acceptance criterion by hand from a clean clone, then update `knowledge-base/operations/commands.md` and `knowledge-base/operations/setup.md` with the real commands.

## Files to touch

<!-- scope:begin -->
- docker-compose.yml
- .env.example
- .gitignore
- apps/backend/.python-version
- apps/backend/.dockerignore
- apps/backend/Dockerfile
- apps/backend/pyproject.toml
- apps/backend/uv.lock
- apps/backend/alembic.ini
- apps/backend/alembic/env.py
- apps/backend/alembic/script.py.mako
- apps/backend/alembic/versions/0001_create_app_meta.py
- apps/backend/app/__init__.py
- apps/backend/app/main.py
- apps/backend/app/config.py
- apps/backend/app/db.py
- apps/backend/app/models/__init__.py
- apps/backend/app/models/app_meta.py
- apps/backend/app/repositories/__init__.py
- apps/backend/app/repositories/app_meta.py
- apps/backend/app/services/__init__.py
- apps/backend/app/services/app_info.py
- apps/backend/app/graphql/__init__.py
- apps/backend/app/graphql/schema.py
- apps/backend/app/graphql/errors.py
- apps/backend/tests/conftest.py
- apps/backend/tests/test_app_info.py
- apps/frontend/.nvmrc
- apps/frontend/.dockerignore
- apps/frontend/Dockerfile
- apps/frontend/package.json
- apps/frontend/package-lock.json
- apps/frontend/tsconfig.json
- apps/frontend/next.config.ts
- apps/frontend/next-env.d.ts
- apps/frontend/eslint.config.mjs
- apps/frontend/.prettierrc.json
- apps/frontend/codegen.ts
- apps/frontend/vitest.config.ts
- apps/frontend/src/graphql/app-info.graphql
- apps/frontend/src/gql/graphql.ts
- apps/frontend/src/lib/graphql-client.ts
- apps/frontend/src/app/layout.tsx
- apps/frontend/src/app/providers.tsx
- apps/frontend/src/app/page.tsx
- apps/frontend/src/app/page.test.tsx
- knowledge-base/operations/commands.md
- knowledge-base/operations/setup.md
<!-- scope:end -->

## Patterns to mirror

None: the repository has no application code yet. A newcomer needs three outside references: Strawberry's FastAPI integration (`strawberry.fastapi.GraphQLRouter`), the layout `alembic init` creates, and the GraphQL Code Generator `typescript` and `typescript-operations` plugins writing one file. The layer folders follow `knowledge-base/ARCHITECTURE.md`, and the error shape follows `knowledge-base/CONVENTIONS.md`.

## Blast radius

- `.claude/scripts/stop-gate-hook.sh` reads the `check:` line under the lint heading of `knowledge-base/operations/commands.md` and runs it at the end of every turn that changed code, with a 100-second timeout. The new check command must finish within a minute and run from the project root. Checked by reading the script.
- `.claude/scripts/batch-preflight.sh` reads the `full suite:` line of the same file, and treats only an empty value, `none`, `None`, or `____` as missing. Today the line says `none yet`, which the script would run as a command. This task replaces it with the real suite command. Checked by reading the script.
- No application code exists, so nothing else depends on the files in scope.

## Answered up front

- Unused code: delete
- Tests: `docker compose exec backend uv run pytest` and `docker compose exec frontend npm test`, both created by this task
- Base: `origin/main` at `f5576c2`. The work starts on a new branch, because `main` is the default branch.
- Questions the build may raise: The Postgres major version follows the open question in `requirement.md`, and 17 is the default. If file changes inside a container do not trigger a reload, the Compose file turns on polling for that service. `node_modules` lives in an anonymous volume, so the mounted source does not hide it. Codegen reads the schema from `http://localhost:8000/graphql`, so the backend runs before codegen does.

## Test seams

- `apps/backend/tests/test_app_info.py` sends the `appInfo` query through FastAPI's test client to the Compose Postgres after migrations. It catches the resolver, service, repository, migration, and error mapping. It misses the frontend and the Compose wiring.
- `apps/frontend/src/app/page.test.tsx` renders the page with a mocked fetch. It catches the rendering of the value and of the error message. It misses the real backend and the generated types against a changed schema.
- A manual run of every acceptance criterion from a clean clone catches the Compose wiring, ports, volume, and reload. It misses nothing the two tests catch, and it is not repeatable without CI.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Agents

## Why one task

## Risks

- A file watcher inside Docker on Linux may miss changes in mounted folders, which breaks the reload criterion until polling is on.
- The generated `src/gql/graphql.ts` goes stale when the schema changes and nobody reruns codegen. CI does not exist yet to catch it.
- Port 5432 may already be taken by a Postgres on the host, so `.env` must move it.

## Rollback

Revert the merge commit. No production system and no shared database depend on this task.
