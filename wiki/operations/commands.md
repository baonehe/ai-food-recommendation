# Commands

Created: 2026-11-03 · Updated: 2026-12-24

## The command that starts the app locally, and the port it binds

`docker compose up` from the project root starts Postgres, the backend, and the frontend. The first start installs dependencies inside the containers, and the backend applies pending migrations before it serves. Postgres publishes `POSTGRES_PORT` from `.env`.

    command: docker compose up
    port: 3000 for the frontend, 8000 for the backend, override with FRONTEND_PORT and BACKEND_PORT in .env

## The command for the full suite, and for a single file or test

Pytest runs the backend suite. Vitest runs the frontend suite. The lines below run both. Either half runs alone.

    full suite: docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test
    single file or test: docker compose exec backend uv run pytest tests/test_health.py::test_health_returns_ok && docker compose exec frontend npm test -- src/app/page.test.tsx -t "shows the schema version that appInfo returns"

## The command for a production build, and where the output lands

`docker compose exec -T frontend npm run build` writes the Next.js production build. The files land under `apps/frontend/.next/`. Deploy to Vercel and Render is still a later task.

    command: docker compose exec -T frontend npm run build
    output path: .next/

## The commands to apply pending migrations and to create a new one

`alembic upgrade head` applies pending files. The backend container also runs that on start. `alembic revision` writes a new file under `apps/backend/alembic/versions/`. The container runs as root, so that file is owned by root.

The venv volume and the uv cache at `/root/.cache/uv` are root-owned too. The compose file does not set a host user, because a non-root user cannot write those paths.

    apply pending: docker compose exec backend uv run alembic upgrade head
    create new: docker compose exec backend uv run alembic revision -m "<message>"

## The command to check lint, and the one that auto-fixes

Ruff checks and formats the backend. mypy checks backend types. ESLint and Prettier check the frontend. `tsc --noEmit` checks frontend types. mypy and `tsc` have no auto-fix. The `check:` line runs all six and needs the containers from `docker compose up`.

    check: docker compose exec -T backend uv run ruff check && docker compose exec -T backend uv run ruff format --check && docker compose exec -T backend uv run mypy app && docker compose exec -T frontend npm run lint && docker compose exec -T frontend npm run format:check && docker compose exec -T frontend npx tsc --noEmit
    auto-fix (or "none"): docker compose exec backend uv run ruff check --fix && docker compose exec backend uv run ruff format && docker compose exec frontend npm run lint -- --fix && docker compose exec frontend npx prettier --write . "!.next"

## The command that imports restaurants and dishes

The import reads a cleaned `.xlsx` file in the template from `docs/PRD.md`. Put the file in `apps/backend/imports/`, which git and the Docker image ignore, so restaurant data never enters the repository. One invalid row stops the import before anything is written. Without `--no-geocode`, restaurants with no coordinates are geocoded through Nominatim at one request per second. `NOMINATIM_USER_AGENT` overrides the User-Agent.

    import: docker compose exec backend uv run python -m app.importer imports/<file>.xlsx
    import without geocoding: docker compose exec backend uv run python -m app.importer imports/<file>.xlsx --no-geocode

| Exit code | Meaning | What to do |
| --- | --- | --- |
| 0 | The import wrote the whole file | Nothing |
| 1 | A row is invalid, with one line per problem, or another error ended the import with a traceback | Fix the file, or read the traceback |
| 2 | The import cannot read the file, or the command's arguments are wrong | Check the path and the arguments |
| 3 | The database is unavailable, or was lost during the import | Start the database, check `DATABASE_URL`, and run the same file again |

## Related

- [Setup](setup.md)
