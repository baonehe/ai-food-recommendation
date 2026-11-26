# Summary of 2026-11-03-backend-app-info

> [!NOTE] Draft
> Created `2026-11-03` · Updated `2026-11-03`

<!-- Status: Draft until the PR is merged · Merged once it is. Set Updated
     whenever this file changes. -->

## What changed

`docker compose up` starts Postgres and a FastAPI backend. The backend applies an Alembic migration on start and serves Strawberry GraphQL at `/graphql`, where the `appInfo` query reads the `schema_version` row of `app_meta` through the resolver, service, and repository layers. Every GraphQL error reaches the client with a code in `extensions.code`, the database connection has timeouts, and CORS allows only the origin in `FRONTEND_ORIGIN`. The frontend is a separate task.

```text
POST /graphql
  app/main.py                      CORS, GraphQLRouter
    app/graphql/schema.py          appInfo, CodedErrors
      app/services/app_info.py     get_schema_version
        app/repositories/app_meta.py   the only Session
          app/db.py                engine, timeouts
```

## Why

The backend half of the walking skeleton is a Compose-started FastAPI service whose GraphQL query reads one value from Postgres through every backend layer.

## Acceptance criteria

- [x] From a clean clone, `cp .env.example .env` followed by `docker compose up` starts the `db` and `backend` services with no other command. · Evidence: `docker compose down -v`, then `docker compose up -d` with `.env` copied from `.env.example`. `docker compose ps` showed `db` healthy and `backend` up.
- [x] The backend container applies pending Alembic migrations before it serves requests, so a fresh database has the `app_meta` table with a `schema_version` row. · Evidence: after `docker compose down -v` and `docker compose up -d`, the first successful query returned `{"data":{"appInfo":{"schemaVersion":"1"}}}`, and the backend command runs `uv run alembic upgrade head` before `uvicorn` in `docker-compose.yml`.
- [x] A POST to `http://localhost:8000/graphql` with the query `{ appInfo { schemaVersion } }` returns the `schema_version` value. · Evidence: `curl -X POST http://localhost:8000/graphql` returned `{"data":{"appInfo":{"schemaVersion":"1"}}}`, and `test_app_info_returns_the_schema_version_stored_in_app_meta` passes.
- [x] The backend port defaults to 8000 and Postgres to 5432. Each one changes through a variable in `.env`, and `.env.example` lists every variable. · Evidence: `docker compose ps` showed `127.0.0.1:8000->8000` and `127.0.0.1:5432->5432`. `env BACKEND_PORT=8100 POSTGRES_PORT=5544 docker compose config` rendered the published ports 8100 and 5544. `.env.example` lists `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `POSTGRES_PORT`, `BACKEND_PORT`, and `FRONTEND_ORIGIN`.
- [x] After `docker compose down` and `docker compose up`, a value changed by hand in `app_meta` is still there, because Postgres keeps its data in a named volume. · Evidence: `psql` set `schema_version` to `2`, then `docker compose down` and `docker compose up -d`, and the query returned `{"data":{"appInfo":{"schemaVersion":"2"}}}`. The value was set back to `1` afterwards.
- [x] Saving a change to a file under `apps/backend/app/` changes the running backend without restarting its container. · Evidence: `touch apps/backend/app/main.py` made the log print `WatchFiles detected changes in 'app/main.py'. Reloading...` and a new server process. `docker compose ps` showed the container still up for 11 seconds, so it was not restarted.
- [x] When the backend cannot reach the database, the `appInfo` query returns an entry in `errors` with `extensions.code` set to `DATABASE_UNAVAILABLE` and no raw exception text. · Evidence: `test_app_info_reports_database_unavailable_without_exception_text` and `test_app_info_reports_database_unavailable_when_a_lock_blocks_the_query` pass. A run with the `db` container stopped returned `{"message":"Database unavailable", ... "code":"DATABASE_UNAVAILABLE"}`.
- [x] The backend allows cross-origin requests from the origin in `FRONTEND_ORIGIN`, which defaults to `http://localhost:3000`, and from no other origin. · Evidence: `test_cors_allows_the_frontend_origin` and `test_cors_refuses_any_other_origin` pass. `main.py` falls back to `http://localhost:3000` when the variable is empty, and `docker-compose.yml` sets the same default.
- [x] The `appInfo` resolver calls a service and holds no business logic, and only the repository opens a database session. · Evidence: `grep -rn "Session|get_engine|create_engine" apps/backend/app` finds `Session(get_engine())` only at `apps/backend/app/repositories/app_meta.py:15`, and the resolver in `apps/backend/app/graphql/schema.py` calls `app_info.get_schema_version()`.
- [x] `uv run ruff check`, `uv run ruff format --check`, and `uv run mypy app` pass in `apps/backend/`. · Evidence: `All checks passed!`, `8 files already formatted`, and `Success: no issues found in 5 source files`, each run with `docker compose exec backend`.
- [x] `apps/backend/tests/test_app_info.py` passes, with a success case and a database-unreachable case. · Evidence: `docker compose exec backend uv run pytest` gave `9 passed in 2.84s`, including `test_app_info_returns_the_schema_version_stored_in_app_meta` and `test_app_info_reports_database_unavailable_without_exception_text`.
- [x] `apps/backend/.python-version` pins Python 3.12, uv writes `uv.lock`, and the Postgres image tag pins a major version. · Evidence: `apps/backend/.python-version` holds `3.12`, `apps/backend/uv.lock` exists, and `docker-compose.yml:3` has `image: postgres:17`.

## Tests

`docker compose exec backend uv run pytest` ran 9 tests and all passed in 2.84 s. `ruff check`, `ruff format --check`, and `mypy app` also pass.

## Evidence

None recorded.

## Merge danger

None: no application code exists, and no baoOS script reads any file in this scope.

## Handover checklist

- [x] Acceptance criteria · Evidence: all 12 criteria above carry a test name or a command result.
- [ ] Lint, type check, tests, build · Not verified for the build, because no build command exists yet. `ruff check`, `ruff format --check`, `mypy app`, and `pytest` all pass.
- [x] Architecture, design system, API contract · Evidence: `review.md` is at Round 2 and `sh .claude/scripts/review-gate.sh . 2026-11-03-backend-app-info` exits 0 with no open 🔴 finding.
- [x] Tests for new behavior · Evidence: each new behavior has a test in `apps/backend/tests/test_app_info.py`, which holds 9.
- [x] Secrets · Evidence: `git check-ignore -v .env` matches `.gitignore:1`, and `git ls-files --others --exclude-standard` lists `.env.example` but no `.env`. `.env.example` holds only the local development placeholders `app`.
- [ ] Documentation · Deferred to `/b-knowledge`. The knowledge-base pages named below still describe the repository before this change, and no README or ADR was written.

## Decisions made without asking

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

## Knowledge base updates

All of these are deferred to `/b-knowledge`. The user approved only the two `commands.md` test lines, which were applied earlier in this run.

1. `knowledge-base/CONVENTIONS.md`, heading "Where the formatter and linter config lives, and what runs it". The page says no config exists. Proposed text: ``Source: `apps/backend/pyproject.toml`, tables `[tool.ruff]` and `[tool.mypy]`. Run `docker compose exec backend uv run ruff check`, `ruff format --check`, and `mypy app`. No frontend config exists yet.``
2. `knowledge-base/CONVENTIONS.md`, heading "Where migrations live, and which environments they may run in without asking". The source is now real. Proposed text: ``Source: `apps/backend/alembic/versions/`. The backend container runs `alembic upgrade head` on every start.``
3. `knowledge-base/CONVENTIONS.md`, heading "Where an internal error becomes a response, and whether its message reaches the user". Add: ``The codes in use are `DATABASE_UNAVAILABLE`, `INTERNAL_ERROR`, and `BAD_REQUEST`. Source: `apps/backend/app/graphql/schema.py`.``
4. `knowledge-base/ARCHITECTURE.md`, the line "No folder exists yet. The paths below are the agreed plan." Proposed text: `apps/backend/app/graphql/`, `services/`, and `repositories/` exist. `models/` and `ai/` do not exist yet. The "Existing exception" cells that say "None, no code yet" become "None" for the resolver and repository rows.
5. `knowledge-base/TESTING.md`, the line "No test exists yet." Proposed text: ``Backend tests live in `apps/backend/tests/` and run with Pytest against the Compose Postgres. No frontend test exists yet.``
6. `knowledge-base/operations/commands.md`. The sentence under the full-suite heading still says "None yet. No test exists." Proposed text: delete that sentence. For the start heading, write `command: docker compose up` and `port: 8000`. The migration and lint lines belong to `2026-11-03-operations-commands`.
7. `knowledge-base/operations/setup.md`. Add the six variables of `.env.example` and the note that the first start on empty volumes installs packages, so port 8000 resets connections until that finishes.
8. `knowledge-base/api/common/error-codes.md`, not recorded. Proposed content is the three codes of item 3 and what each one means.

No broken pointer: `sh .claude/scripts/kb-pointer-check.sh .` printed nothing.

## Rollback

One-way. Revert the merge commit to remove the code, but the migration has no `downgrade()`, so a database that already ran `0001_create_app_meta` keeps the `app_meta` table. Only local databases exist today, and `docker compose down -v` removes the table with its volume. Nothing outside this slice depends on it yet.
