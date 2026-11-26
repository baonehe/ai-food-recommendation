# Progress on 2026-11-03-backend-app-info

> [!SUCCESS] Complete
> Created `2026-11-03` · Updated `2026-11-03` · Started at `f5576c296c90688b407053c3c96cc7326511252f`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. `docker-compose.yml` with the `db` service (Postgres image pinned to a major version, a named data volume, a health check, port from `.env`) and the `backend` service (uv image, mounted source, port from `.env`, started after the database is healthy). Add `.env.example` and a `.gitignore` that covers `.env`, `.venv/`, `node_modules/`, and `.next/`.
- [x] 2. `pyproject.toml` with FastAPI, Strawberry, SQLAlchemy, Alembic, and the Postgres driver, plus Ruff, mypy, and pytest settings. Add `uv.lock` and `.python-version`.
- [x] 3. `alembic.ini`, `alembic/env.py` reading the database URL from the environment, and migration `0001_create_app_meta.py`, which creates `app_meta` and seeds `schema_version`.
- [x] 4. `app/db.py` with settings, engine, and session. `app/repositories/app_meta.py` reads one key with a SQLAlchemy Core table. `app/services/app_info.py` returns the schema version. `app/graphql/schema.py` defines `appInfo` and maps a database error to `DATABASE_UNAVAILABLE`. `app/main.py` mounts the router at `/graphql` and allows the frontend origin from `FRONTEND_ORIGIN` in `.env` through CORS, for `2026-11-03-frontend-app-info`.
- [x] 5. `tests/test_app_info.py` with a success case against the Compose database and a database-unreachable case.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

- The `backend` image is `ghcr.io/astral-sh/uv:0.9.30-python3.12-bookworm-slim`. The tag for the local uv 0.12.23 does not exist, and 0.9.30 is what the floating `python3.12-bookworm-slim` tag holds today. Undo by editing the tag in `docker-compose.yml`.
- `.gitignore` also lists `__pycache__/`, `.mypy_cache/`, `.ruff_cache/`, and `.pytest_cache/`, because the mounted `apps/backend/` collects them on the host. Undo by deleting those four lines.
- The test for item 5 was written before the code of item 4, because the failing test is what test-driven development needs first. Both items are ticked together.
- `tests/test_app_info.py` holds 9 tests, not 2. Three cover the CORS allow and refuse criteria and a pooled connection that Postgres cuts. Four were added after review round 1: a missing `schema_version` row, a missing table, an invalid query, and a lock that blocks the query. Undo by deleting those tests together with the code each one covers.
- `httpx2` replaces `httpx` in the dev group, because Starlette's `TestClient` warns that `httpx` is deprecated. Undo by renaming it back and running `uv lock`.
- `[tool.ruff.lint.isort]` lists `alembic` as third-party, because the project folder `alembic/` made Ruff read the package as first-party.
- `alembic/versions/0001_create_app_meta.py` has no `downgrade()`, because `knowledge-base/CONVENTIONS.md` says production recovers forward.
- The doubt review changed four things: `pg_isready -h 127.0.0.1` in the health check, `FRONTEND_ORIGIN` defaulting when empty, `pool_pre_ping=True`, and ports bound to `127.0.0.1`. A second doubt round was not run. A real run from empty volumes, the tests, and the three checks cover the changes.
- Review round 1 fix, error codes: `app/graphql/schema.py` has a `CodedErrors` extension that subclasses Strawberry's `MaskErrors`. An error with no `extensions.code` becomes `INTERNAL_ERROR` with the message "Internal error" when an exception caused it, and `BAD_REQUEST` with its own message when the query itself is wrong. An error that already has a code is untouched. Nothing else in the repository depends on the error shape yet. Undo by removing the extension from `strawberry.Schema(...)` and the three tests that name these codes.
- Review round 1 fix, timeouts: the engine sets `statement_timeout` 5000 ms, `lock_timeout` 2000 ms, and `tcp_user_timeout` 5000 ms. A lock or a stalled statement now ends as `OperationalError`, so it answers `DATABASE_UNAVAILABLE`. The `tcp_user_timeout` setting for a half-open connection has no test, because the suite cannot create one. Undo by editing `connect_args` in `app/db.py` and deleting the lock test.
- `.gitignore` also lists `.claude/plane.yml` and `docs/review/`, on the user's answer at `/b-ship`, so `scope-check.sh` no longer flags the Plane config and the generated review page. Undo by deleting those two lines.
- The venv lives in the named volume `backend_venv` at `/opt/venv` through `UV_PROJECT_ENVIRONMENT`, so `uv sync` writes no root-owned `.venv/` into the host folder.
- Branch `feat/backend-app-info` created from `main` at `f5576c2`, because the plan says the work starts on a new branch. Undo with `git switch main` and `git branch -D feat/backend-app-info`.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- The `appInfo` resolver runs a synchronous database call on the event loop, so a slow database still blocks other requests, now for at most the 5-second `statement_timeout`. An async engine or a thread pool is the fix.
- `DATABASE_URL` in `docker-compose.yml` is built from `POSTGRES_PASSWORD` without URL encoding, so a password with `@`, `:`, `/`, or `#` breaks the URL and the driver error prints part of it.
- The resolver imports `sqlalchemy.exc` to map the error. Translating the driver error in the repository into a domain error would keep the resolver free of the driver.
- `scope-check.sh` reported `.claude/plane.yml` and the generated `docs/review/` page as outside the scope. Neither was written by this task, and both are in `.gitignore` now. `test-gate.sh` counts the review page as a change after `test-report.md`, so a `/b-review` run after `/b-test` makes `/b-ship` ask for another `/b-test`. The gate could skip `docs/review/`.

## Blocked on
<!-- Questions waiting on the user or the client. -->
