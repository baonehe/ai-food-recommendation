# frontend-app-info

> [!SUCCESS] Agreed
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

Blocked by: 2026-11-03-backend-app-info

## What the client asked for

walking skeleton: apps/frontend Next.js and apps/backend FastAPI run together with Docker Compose

This is slice 2 of 4 of `2026-11-03-walking-skeleton`.

## What this actually means

`docker compose up` also starts a Next.js frontend. Its home page calls the backend's `appInfo` query and shows the schema version, or an error message when the query fails. Strict TypeScript, ESLint, Prettier, and Vitest land here.

## Acceptance criteria

- [ ] From a clean clone, `cp .env.example .env` followed by `docker compose up` starts the `frontend`, `backend`, and `db` services with no other command.
- [ ] `http://localhost:3000` shows the `schema_version` value from `app_meta`.
- [ ] The frontend port defaults to 3000 and changes through a variable in `.env`, which `.env.example` lists.
- [ ] Saving a change to a file under `apps/frontend/` changes the running page without restarting its container.
- [ ] When the response to `appInfo` holds `errors`, the page shows an error message in place of the value and no raw error text.
- [ ] TypeScript runs in strict mode. `npm run lint` and `npm run format:check` pass in `apps/frontend/`.
- [ ] `apps/frontend/src/app/page.test.tsx` passes, with a value case and an error case.
- [ ] `apps/frontend/.nvmrc` pins Node 22, and npm writes `package-lock.json`.

## Out of scope

- GraphQL Code Generator and TanStack Query, which are `2026-11-03-frontend-typed-query`
- The operations pages, which are `2026-11-03-operations-commands`
- Everything listed under Out of scope in `2026-11-03-walking-skeleton`

## Open questions

## Questions asked

- Q1 to Q8 of `2026-11-03-walking-skeleton`, with the answers recorded there. Source: `knowledge-base/tasks/2026-11-03-walking-skeleton/requirement.md`.
- How should the 48-file task split? Answer pending in the `/b-tickets` approval.

## Recorded rules checked

- None: `knowledge-base/` has no `domain/` page yet.
- `knowledge-base/ARCHITECTURE.md`: a UI component holds no business logic. The page only fetches and renders.
- `knowledge-base/CONVENTIONS.md`: the frontend writes the text the user sees from the error code. This slice follows it.
