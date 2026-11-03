# Plan for frontend-app-info

> [!SUCCESS] Approved
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature` · Requirement `1153527321 2674`

## Options considered

The data shape is the backend's `AppInfo { schemaVersion: String! }`. The page holds one of three states: loading, a value, or an error code.

### Option A: `client component with fetch`

`page.tsx` is a client component that posts the query to the backend URL from `NEXT_PUBLIC_API_URL` and renders the three states. The cost is that the browser calls the backend directly, so the backend must allow the frontend origin through CORS.

### Option B: `server component with fetch`

`page.tsx` fetches on the Next.js server inside the Compose network. The cost is that the next slice moves the fetch into TanStack Query on the client, so this code is rewritten one slice later.

### Recommendation

Option A, because the next slice keeps the same client-side shape and only replaces the fetch call.

## Breakdown

1. Add the `frontend` service to `docker-compose.yml`: the Node 22 image, mounted source, an anonymous volume for `node_modules`, `npm ci` and `npm run dev` as one command, port from `.env`. Add its variables to `.env.example`.
2. `package.json` with Next.js, React, ESLint, Prettier, Vitest, and Testing Library, and the scripts `dev`, `lint`, `format:check`, and `test`. Add `package-lock.json`, `.nvmrc`, strict `tsconfig.json`, `next.config.ts`, `next-env.d.ts`, `eslint.config.mjs`, `.prettierrc.json`, and `vitest.config.ts`.
3. `src/lib/graphql-client.ts` posts a query and returns either data or an error code. `src/app/layout.tsx` and `src/app/page.tsx` render the value or an error message.
4. `src/app/page.test.tsx` with a value case and an error case, using a mocked fetch.

## Files to touch

<!-- scope:begin -->
- docker-compose.yml
- .env.example
- apps/frontend/.nvmrc
- apps/frontend/package.json
- apps/frontend/package-lock.json
- apps/frontend/tsconfig.json
- apps/frontend/next.config.ts
- apps/frontend/next-env.d.ts
- apps/frontend/eslint.config.mjs
- apps/frontend/.prettierrc.json
- apps/frontend/vitest.config.ts
- apps/frontend/src/lib/graphql-client.ts
- apps/frontend/src/app/layout.tsx
- apps/frontend/src/app/page.tsx
- apps/frontend/src/app/page.test.tsx
<!-- scope:end -->

## Patterns to mirror

- `docker-compose.yml`, the `backend` service from `2026-11-03-backend-app-info`: mounted source, port from `.env`, one start command.
- `apps/backend/app/graphql/schema.py` from the same slice: the `DATABASE_UNAVAILABLE` code that the page turns into a message.

## Blast radius

- The backend must allow the frontend origin through CORS. That change sits in `apps/backend/app/main.py`, which is outside this scope, so `2026-11-03-backend-app-info` adds the CORS setting for the origin in `.env`. Checked by reading that slice's plan.

## Answered up front

- Unused code: delete
- Tests: `docker compose exec frontend npm test`
- Base: `origin/main` after `2026-11-03-backend-app-info` merges
- Questions the build may raise: If saves inside the container do not trigger a reload, the service sets `WATCHPACK_POLLING=true`.

## Test seams

- `src/app/page.test.tsx` renders the page with a mocked fetch. It catches the value and error rendering. It misses the real backend and CORS.
- A manual run of the Compose criteria catches the wiring, CORS, port, and reload.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Agents

## Why one task

Within limit: 15 files, limit 15.

## Risks

- A CORS mismatch shows as a network error in the browser and not in the test.

## Rollback

Revert the merge commit. The backend slice keeps working alone.
