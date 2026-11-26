---
name: verify-ai-food-recommendation
description: Launch, health-check, and drive the AI food recommendation app (Next.js web UI over a FastAPI GraphQL backend and Postgres) to prove a change works in the running app. Use it when a task needs the real app driven, a screenshot, or API responses as evidence, not just unit tests.
---

# Verify ai-food-recommendation

Last proved: 2026-11-26 at 0630e16

The app is a Next.js page at `/` that calls a FastAPI GraphQL endpoint at `/graphql`, which reads Postgres. A user touches the web page, so the web UI is the surface, and the GraphQL API is the second surface for fields the page does not show. This skill proves a change by starting an isolated copy of the stack, checking it is healthy, driving the page in a separate headless Chrome and the API with curl, and keeping the evidence outside the repo.

## Launch

Another project's Postgres owns host port 5432 on this machine, so every command below overrides the ports and the Compose project name. The overrides keep this run apart from any stack started with a bare `docker compose up`.

The ports are 15432 for Postgres, 18000 for the backend, 13000 for the frontend, and 19222 for the Chrome DevTools endpoint. The backend and frontend run from bind mounts of `apps/`, so the build under test is the working tree.

If `.env` is missing, copy `.env.example` to `.env` first. Nothing else needs seeding, auth, or credentials. Migration `0001_create_app_meta` creates `app_meta` and the `schema_version` row, and the backend applies it on start.

Start the stack and wait for all three services to be healthy. The first start installs dependencies and can take several minutes, so run it in the foreground with a 10 minute timeout.

```bash
env COMPOSE_PROJECT_NAME=verify-food POSTGRES_PORT=15432 BACKEND_PORT=18000 FRONTEND_PORT=13000 FRONTEND_ORIGIN=http://localhost:13000 docker compose up -d --wait --wait-timeout 540
```

The ready signal is exit code 0 with `Container verify-food-db-1 Healthy`, `verify-food-backend-1 Healthy`, and `verify-food-frontend-1 Healthy` in the output.

Start the browser only when a drive needs the web page. It uses its own temporary profile, so it never touches the user's Chrome. Run it in the background and keep it for the whole run.

```bash
google-chrome --headless=new --remote-debugging-port=19222 --user-data-dir=/tmp/verify-food-chrome --no-first-run --no-default-browser-check about:blank
```

The browser is ready when this prints a JSON document with a `webSocketDebuggerUrl`.

```bash
curl -s -m 5 http://127.0.0.1:19222/json/version
```

## Doctor

Read-only. Run it before the first drive and again whenever a drive looks wrong. Run each command as its own call and compare with the expected result.

Services are up. Expect `backend`, `db`, and `frontend` each `running` and `healthy`.

```bash
env COMPOSE_PROJECT_NAME=verify-food POSTGRES_PORT=15432 BACKEND_PORT=18000 FRONTEND_PORT=13000 FRONTEND_ORIGIN=http://localhost:13000 docker compose ps --format '{{.Service}} {{.State}} {{.Health}}'
```

The backend port belongs to this run. Expect `127.0.0.1:18000`.

```bash
env COMPOSE_PROJECT_NAME=verify-food POSTGRES_PORT=15432 BACKEND_PORT=18000 FRONTEND_PORT=13000 FRONTEND_ORIGIN=http://localhost:13000 docker compose port backend 8000
```

The backend answers and reaches the database. Expect `200` and a body of `{"data":{"health":"ok","appInfo":{"dbSchemaVersion":"1"}}}` in the saved file.

```bash
curl -s -m 10 -o /tmp/verify-food-doctor.json -w "%{http_code}\n" -X POST http://localhost:18000/graphql -H 'content-type: application/json' -d '{"query":"{ health appInfo { dbSchemaVersion } }"}'
```

The frontend answers. Expect `200`.

```bash
curl -s -m 60 -o /dev/null -w "%{http_code}\n" http://localhost:13000/
```

The build is the working tree. Record the revision with the evidence.

```bash
git rev-parse --short HEAD
```

## Drive

The recipe for each feature is in `wiki/features/`. This section holds what every recipe shares.

API drives use curl against `http://localhost:18000/graphql`. Save each response with `-o` into the evidence folder and read it with the Read tool, because a Bash call may not use a pipe.

```bash
curl -s -m 10 -o "$HOME/.cache/verify-ai-food-recommendation/evidence/<feature>/<name>.json" -X POST http://localhost:18000/graphql -H 'content-type: application/json' -d '{"query":"{ health }"}'
```

Web drives use `browser-use` attached to the Chrome from Launch. Set `BU_CDP_URL` on every call so the daemon never attaches to another browser. Open the page once per drive with `new_tab`, then read the page text and take a screenshot. The server renders `Loading…` first and the client fetch replaces it, so poll the text for up to 12 seconds before judging.

```bash
BU_CDP_URL=http://127.0.0.1:19222 browser-use <<'PY'
import time
new_tab("http://localhost:13000/")
wait_for_load()
for _ in range(24):
    text = js("document.body.innerText")
    if text.strip() != "Loading…":
        break
    time.sleep(0.5)
print(text)
capture_screenshot("/home/baotdg/.cache/verify-ai-food-recommendation/evidence/<feature>/<name>.png")
PY
```

Stable handles on the page are the paragraph text, `role="status"` for the loading state, and `role="alert"` for an error. The page has no inputs, links, or buttons.

Stop and start the database with `docker compose stop db` and `docker compose start db`, using the env prefix from Launch, to drive the failure states. After `start`, run `docker compose up -d --wait --wait-timeout 120` with the same prefix before the next drive.

## Evidence

Drive the real path. The page talks to the backend over `NEXT_PUBLIC_API_URL`, and the API drives hit the same `/graphql` endpoint the page uses. Never import app modules or query Postgres to fake a response.

Save evidence under `$HOME/.cache/verify-ai-food-recommendation/evidence/<feature>/`. The folder is outside the repo, and Cleanup keeps it. Create it before the first drive.

For each drive capture the action (the query text or the URL), the result (the saved response or the page text), and a screenshot for web drives. Add the output of `git rev-parse --short HEAD` and the Doctor results to `<feature>/run.txt`. No drive writes files or rows, so the only side effect to check is that the database still answers after a failure drive.

## Cleanup

Run it after every attempt, passed or failed. It removes this run's containers, network, and scratch files, and keeps the Postgres volume and the evidence folder.

Stop the stack.

```bash
env COMPOSE_PROJECT_NAME=verify-food POSTGRES_PORT=15432 BACKEND_PORT=18000 FRONTEND_PORT=13000 FRONTEND_ORIGIN=http://localhost:13000 docker compose down
```

Find the Chrome this run started by its DevTools port, then kill that process id. Never kill by process name.

```bash
ss -ltnpH sport = :19222
```

```bash
kill <pid from the ss line>
```

Remove the scratch profile and the saved Doctor response.

```bash
rm -rf /tmp/verify-food-chrome /tmp/verify-food-doctor.json
```

To reset the database to a fresh migration, add `-v` to the `docker compose down` line. That deletes only the `verify-food_*` volumes.

## Helpers

None.

## Related

- [Feature map](../../../wiki/features/README.md)
