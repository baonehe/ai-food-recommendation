# Plan for backend-app-info

> [!SUCCESS] Approved
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature` · Requirement `3958696755 3788`

## Options considered

The data shape comes first. The table `app_meta` has `key` as a text primary key and `value` as non-null text, and the migration seeds the row `schema_version`. The GraphQL type is `AppInfo { schemaVersion: String! }`, and the query is `appInfo: AppInfo!`.

### Option A: `run the uv image with mounted source`

The `backend` service uses the official uv image for Python 3.12, mounts `apps/backend/`, and runs `uv sync`, `alembic upgrade head`, and `uvicorn --reload` as one command. No Dockerfile is needed. The cost is that `uv sync` runs on every container start, which a named cache volume keeps short.

### Option B: `build a development Dockerfile`

A Dockerfile installs the dependencies into the image, and Compose mounts the source over it. The cost is two more files, a rebuild after every dependency change, and a slice over the 15-file limit.

### Recommendation

Option A, because it keeps the slice within the file limit and a dependency change needs no rebuild.

## Breakdown

1. `docker-compose.yml` with the `db` service (Postgres image pinned to a major version, a named data volume, a health check, port from `.env`) and the `backend` service (uv image, mounted source, port from `.env`, started after the database is healthy). Add `.env.example` and a `.gitignore` that covers `.env`, `.venv/`, `node_modules/`, and `.next/`.
2. `pyproject.toml` with FastAPI, Strawberry, SQLAlchemy, Alembic, and the Postgres driver, plus Ruff, mypy, and pytest settings. Add `uv.lock` and `.python-version`.
3. `alembic.ini`, `alembic/env.py` reading the database URL from the environment, and migration `0001_create_app_meta.py`, which creates `app_meta` and seeds `schema_version`.
4. `app/db.py` with settings, engine, and session. `app/repositories/app_meta.py` reads one key with a SQLAlchemy Core table. `app/services/app_info.py` returns the schema version. `app/graphql/schema.py` defines `appInfo` and maps a database error to `DATABASE_UNAVAILABLE`. `app/main.py` mounts the router at `/graphql` and allows the frontend origin from `FRONTEND_ORIGIN` in `.env` through CORS, for `2026-11-03-frontend-app-info`.
5. `tests/test_app_info.py` with a success case against the Compose database and a database-unreachable case.

## Files to touch

<!-- scope:begin -->
- docker-compose.yml
- .env.example
- .gitignore
- apps/backend/.python-version
- apps/backend/pyproject.toml
- apps/backend/uv.lock
- apps/backend/alembic.ini
- apps/backend/alembic/env.py
- apps/backend/alembic/versions/0001_create_app_meta.py
- apps/backend/app/main.py
- apps/backend/app/db.py
- apps/backend/app/repositories/app_meta.py
- apps/backend/app/services/app_info.py
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_app_info.py
<!-- scope:end -->

## Patterns to mirror

None: the repository has no application code yet. A newcomer needs Strawberry's FastAPI integration (`strawberry.fastapi.GraphQLRouter`) and the `env.py` that `alembic init` generates. The package folders have no `__init__.py`, so `pyproject.toml` sets pytest's `pythonpath` and mypy's `explicit_package_bases`.

## Blast radius

None: no application code exists, and no baoOS script reads any file in this scope.

## Answered up front

- Unused code: delete
- Tests: `docker compose exec backend uv run pytest`
- Base: `origin/main` at `f5576c2`. The work starts on a new branch, because `main` is the default branch.
- Questions the build may raise: The Postgres major version follows the open question, and 17 is the default. The uv image tag is pinned to the uv version current at build time. If saves inside the container do not trigger a reload, `uvicorn` gets `--reload` with polling through `WATCHFILES_FORCE_POLLING`.

## Test seams

- `tests/test_app_info.py` sends `appInfo` through FastAPI's test client to the Compose Postgres. It catches the resolver, service, repository, migration, and error mapping. It misses the Compose wiring.
- A manual run of the Compose criteria catches ports, the volume, migrations on start, and reload. It is not repeatable without CI.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Agents

## Why one task

Within limit: 15 files, limit 15.

## Risks

- Port 5432 may already be taken by a Postgres on the host, so `.env` must move it.
- `uv sync` on every start needs network access the first time.

## Rollback

Revert the merge commit. Nothing outside this slice depends on it yet.
