# Setup

Created: 2026-11-03 · Updated: 2026-12-29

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

## The pre-push hook that checks lint and types

The hook at `.githooks/pre-push` runs the `check:` line of `commands.md` before a push that updates a branch. It is off until you turn it on in your clone.

    turn on: git config core.hooksPath .githooks
    turn off: git config --unset core.hooksPath

A failed check stops the push. So does a missing or empty `check:` line, a failing Docker Compose, or a `backend` or `frontend` container that is not running. The checks read the files on disk, and the hook warns when those differ from what you push. A push that only deletes branches or pushes tags runs no check.

To skip the hook once, run `git push --no-verify`.

While the hook is on, your own hooks in `.git/hooks` do not run.

The containers check the files of the folder that started them. A push from a linked worktree or a second clone stops, so push from there with `git push --no-verify`.

A push runs the hook and the `check:` line of the checked-out branch. Before you push from someone else's branch, read `.githooks/pre-push` and that line, or push with `git push --no-verify`.

## Related

- [Commands](commands.md)
