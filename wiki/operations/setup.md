# Setup

Created: 2026-11-03 · Updated: 2026-11-11

## Where the tool versions are pinned, and the steps from a clean checkout

`apps/frontend/.nvmrc` pins Node. `apps/backend/.python-version` pins Python. `docker-compose.yml` pins the Postgres image and the backend and frontend images.

`apps/frontend/package-lock.json` and `apps/backend/uv.lock` pin the packages.

From a clean clone, install Docker with Compose, copy `.env.example` to `.env`, fill in `POSTGRES_USER`, `POSTGRES_PASSWORD`, and `POSTGRES_DB` with any local values, and run `docker compose up`. CI fills those three with its own values.

That starts `db`, `backend`, and `frontend`. The first start installs dependencies inside the containers.

## Which services this needs and how to get each running locally

| Service | How to run it locally | Stand-in if it cannot run locally |
| --- | --- | --- |
| PostgreSQL | `docker compose up` starts `db` | None, always local |
| Backend | `docker compose up` starts `backend` | None, always local |
| Frontend | `docker compose up` starts `frontend` | None, always local |
| Redis | Not used | None |
| OpenAI API | Cannot run locally | A dev key in `.env` for manual runs. Tests mock the provider |

The backend service runs as root. A file it writes into `apps/backend/`, including a new migration, is owned by root. `commands.md` records why the compose file leaves that user in place.

## The one command that proves setup worked

The host port in this URL is `BACKEND_PORT` from `.env`. A clean clone copies that value from `.env.example`.

    command: curl -s -X POST http://localhost:8000/graphql -H 'content-type: application/json' -d '{"query":"{ appInfo { dbSchemaVersion } }"}'
    expected output: {"data":{"appInfo":{"dbSchemaVersion":"1"}}}

## Related

- [Commands](commands.md)
