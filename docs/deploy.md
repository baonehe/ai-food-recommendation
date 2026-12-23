# Deploy

Created: 2026-12-18 · Updated: 2026-12-23

The frontend runs on Vercel, the backend on Render, the database on Supabase, all serving production from `main`.

## Production

| Part | Where | Region |
| --- | --- | --- |
| Frontend | https://ai-food-recommendation-sigma.vercel.app | Vercel |
| Backend | https://baozi-food-api.onrender.com/graphql | Render, Singapore, free plan |
| Database | Supabase project `givcmmhuchuhvdudxvnq` | Singapore (`ap-southeast-1`) |

Verified on 2026-12-18: the backend answered `{ health appVersion appInfo { dbSchemaVersion } }` with `ok`, `0.1.0`, and `1`, so it reached Supabase and the migrations had run. A CORS preflight from the Vercel origin returned 200 with that origin allowed, and the frontend bundle calls the Render URL.

## What the repository provides

| File | Purpose |
| --- | --- |
| `apps/backend/Dockerfile` | Production backend image. It applies pending migrations, then starts Uvicorn on `$PORT` as a non-root user |
| `render.yaml` | Render Blueprint for the backend: Singapore, free plan, health check on `{ health }`, deploys only after GitHub checks pass, rebuilds only when `apps/backend/` changes |

## How a change reaches production

Work happens on `dev`. A pull request from `dev` into `main` runs CI, and GitHub branch protection on `main` requires the `ci` check, also for admins. After the merge, Render deploys the backend once the checks on the `main` commit pass, and Vercel deploys the frontend.

## Settings held in the accounts

| Where | Variable | Value |
| --- | --- | --- |
| Render | `DATABASE_URL` | Supabase session pooler URI with the `postgresql+psycopg://` scheme and `?sslmode=require`. Never in the repository |
| Render | `FRONTEND_ORIGIN` | `https://ai-food-recommendation-sigma.vercel.app`, no trailing slash |
| Vercel | `NEXT_PUBLIC_API_URL` | `https://baozi-food-api.onrender.com/graphql`. Read at build time, so a change needs a redeploy |
| Vercel | Root Directory | `apps/frontend` |

The Supabase connection string comes from the Connect dialog, Direct tab, Session pooler method. The direct connection is avoided because it may be IPv6 only.

Never set `GRAPHQL_INTROSPECTION` on Render. Without it the backend refuses introspection. With the value `on`, one small anonymous request can block the whole backend, as pattern 11 of `docs/architecture/backend.md` explains. The GraphiQL page at `/graphql` therefore shows no schema docs in production.

## Check

    curl -s 'https://baozi-food-api.onrender.com/graphql?query=%7Bhealth%20appInfo%7BdbSchemaVersion%7D%7D'

Expected: `{"data":{"health":"ok","appInfo":{"dbSchemaVersion":"1"}}}`.

## Failed database checks

This query needs no token. It returns how many database checks have failed, and since when the backend has been counting:

    curl -s -H 'content-type: application/json' -d '{"query":"{ databaseCheckFailures { count since } }"}' https://baozi-food-api.onrender.com/graphql

Example reply: `{"data":{"databaseCheckFailures":{"count":0,"since":"2026-12-23T06:32:54.615787+00:00"}}}`.

- The backend checks the database only when someone has a page of the app open and visible, or sends `databaseReachable`. A count of 0 can therefore also mean that no check ran.
- One outage raises the count once per failed check.
- A restart of the backend resets the count to 0 and sets a new `since`. That happens on a deploy, after a crash, and when Render stops the idle service and the next request starts it again.

To find earlier failures, search the log of the Render service for `database.unreachable`. Each failed check writes one line with the class of the error, such as `database.unreachable error_class=OperationalError`. The project has not recorded how long Render keeps a log.

The class `TimeoutError` means the check did not finish within 8 seconds. That can happen while the database is up, because at most four checks run at once and the others wait for their turn.

## Later variables

Step 5 adds `SUPABASE_URL`, `OPENAI_API_KEY`, `OPENAI_MODEL`, `OPENAI_INPUT_USD_PER_MTOK`, `OPENAI_OUTPUT_USD_PER_MTOK` on Render, and `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` on Vercel. `docs/technical-design.md` lists what each does.

## Known limits

- The free Render plan stops an idle service, and the next request waits for it to start. The frontend gives up after 10 seconds, so the first visit after a quiet period may show a network error until the backend is up.
- Vercel preview deployments have their own URLs, which the backend's CORS setting does not allow. Only the production URL works against the backend.
- Production migrations run only when the container starts on Render, never by hand, as `wiki/CONVENTIONS.md` requires.
- Importing restaurants into production means running the import script locally with the production `DATABASE_URL`.
