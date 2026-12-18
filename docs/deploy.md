# Deploy

Created: 2026-12-18

The frontend runs on Vercel, the backend on Render, the database on Supabase. Each step below happens in the owner's accounts, so the repository can prepare it but not do it.

## What the repository provides

| File | Purpose |
| --- | --- |
| `apps/backend/Dockerfile` | Production backend image. It applies pending migrations, then starts Uvicorn on `$PORT` as a non-root user |
| `render.yaml` | Render Blueprint for the backend: Singapore, free plan, health check on `{ health }`, deploys only after GitHub checks pass, rebuilds only when `apps/backend/` changes |

The image was built and run against the local database on 2026-12-18: migrations applied and `{ health appInfo { dbSchemaVersion } }` returned `ok` and `1`.

## One-time setup

1. **Supabase.** Create a project in a region near Singapore. Copy the session pooler connection string, change the scheme to `postgresql+psycopg://`, and add `?sslmode=require`. That is `DATABASE_URL`.
2. **GitHub.** In the repository settings, protect `main` and require the `ci` check, so nothing reaches `main` without CI. Render waits for the same check before it deploys.
3. **Render.** New Blueprint, pick this repository. Render reads `render.yaml` and asks for `DATABASE_URL` and `FRONTEND_ORIGIN`. Use the Vercel URL from step 4 for `FRONTEND_ORIGIN`, then redeploy once it is known.
4. **Vercel.** Import the repository with Root Directory `apps/frontend`. Set `NEXT_PUBLIC_API_URL` to `https://<render service>.onrender.com/graphql`.

## Check

    curl -s 'https://<render service>.onrender.com/graphql?query=%7Bhealth%20appInfo%7BdbSchemaVersion%7D%7D'

Expected: `{"data":{"health":"ok","appInfo":{"dbSchemaVersion":"1"}}}`. Then open the Vercel URL and see the schema version on the home page.

## Later variables

Step 5 adds `SUPABASE_URL`, `OPENAI_API_KEY`, `OPENAI_MODEL`, `OPENAI_INPUT_USD_PER_MTOK`, `OPENAI_OUTPUT_USD_PER_MTOK` on Render, and `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY` on Vercel. `docs/technical-design.md` lists what each does.

## Known limits

- The free Render plan stops an idle service, and the next request waits for it to start.
- Production migrations run only when the container starts on Render, never by hand, as `wiki/CONVENTIONS.md` requires.
- Importing restaurants into production means running the import script locally with the production `DATABASE_URL`.
