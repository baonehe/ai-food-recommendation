# Summary of 2026-11-03-frontend-app-info

> [!NOTE] Draft
> Created `2026-11-03` · Updated `2026-11-03`

<!-- Status: Draft until the PR is merged · Merged once it is. Set Updated
     whenever this file changes. -->

## What changed

`docker compose up` now also starts a Next.js frontend on port 3000. Its home page posts the `appInfo` query to the backend and shows the schema version, or a message written from the error code when the query fails. Strict TypeScript, ESLint, Prettier, and Vitest are set up here, and the page has a document title.

```text
apps/frontend/src
  app/layout.tsx        html shell, document title
  app/page.tsx          loading, value, or error message from the code
  lib/graphql-client.ts postQuery returns data or an error code
  app/page.test.tsx     6 Vitest tests with a mocked fetch
```

Correct hypothesis: `apps/frontend/src/app/layout.tsx` exports no `metadata`, so Next serves a document with no `<title>` · Evidence: `grep -n -E "metadata|use client" apps/frontend/src/app/layout.tsx` printed nothing, `grep -c "<title" /tmp/home-debug.html` printed `0`, and `python3 /tmp/check_title.py` exited 1 with `head_title_elements=0`.

## Why

The frontend half of the walking skeleton is a Compose-started Next.js page that shows the value the backend reads from Postgres.

## Acceptance criteria

- [x] From a clean clone, `cp .env.example .env` followed by `docker compose up` starts the `frontend`, `backend`, and `db` services with no other command. · Evidence: `docker compose down -v`, `cp .env.example .env`, then `docker compose up -d`. `docker compose ps` showed the three services up, with `db` healthy and ports `127.0.0.1:3000`, `8000`, and `5432`.
- [x] `http://localhost:3000` shows the `schema_version` value from `app_meta`. · Evidence: after that clean start, a headless Chrome run printed `body: 'Schema version: 1'`, and the backend answered `{"data":{"appInfo":{"schemaVersion":"1"}}}`.
- [x] The frontend port defaults to 3000 and changes through a variable in `.env`, which `.env.example` lists. · Evidence: `.env.example:6` is `FRONTEND_PORT=3000` and `docker compose ps` showed `127.0.0.1:3000->3000`. `env FRONTEND_PORT=3100 docker compose config` rendered the published port 3100 and the backend's `FRONTEND_ORIGIN` as `http://localhost:3100`.
- [x] Saving a change to a file under `apps/frontend/` changes the running page without restarting its container. · Evidence: during the build, a changed string in `apps/frontend/src/app/page.tsx` showed as `Schema version (live): 1` in Chrome, and `docker compose ps frontend` showed the container up, not restarted. The change was reverted.
- [x] When the response to `appInfo` holds `errors`, the page shows an error message in place of the value and no raw error text. · Evidence: the test `shows a message written from the error code and no raw error text` passes. With the `db` container stopped, Chrome showed `The database is unavailable. Try again in a moment.` in a `p` with `role="alert"`.
- [x] TypeScript runs in strict mode. `npm run lint` and `npm run format:check` pass in `apps/frontend/`. · Evidence: `apps/frontend/tsconfig.json:7` is `"strict": true`, and `npx tsc --noEmit` printed no error. `npm run lint` and `npm run format:check` ran in the `frontend` container with `All matched files use Prettier code style!`.
- [x] `apps/frontend/src/app/page.test.tsx` passes, with a value case and an error case. · Evidence: `docker compose exec frontend npm test` gave `6 passed (6)`, including `shows the schema version that appInfo returns` and `shows a message written from the error code and no raw error text`.
- [x] `apps/frontend/.nvmrc` pins Node 22, and npm writes `package-lock.json`. · Evidence: `cat apps/frontend/.nvmrc` printed `22`, and `ls -l apps/frontend/package-lock.json` showed a 272635 byte file.

## Tests

`docker compose exec frontend npm test` ran 6 tests and all passed in 0.90 s. The suite in `operations/commands.md`, `docker compose exec backend uv run pytest`, ran 9 tests and all passed. `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` pass.

A Chrome run covered the value state and the error state. The page title is `AI Food Recommendation`. The console holds one error, a 404 for `/favicon.ico`.

## Evidence

None recorded.

## Merge danger

- The backend must allow the frontend origin through CORS. That change sits in `apps/backend/app/main.py`, which is outside this scope, so `2026-11-03-backend-app-info` adds the CORS setting for the origin in `.env`. Checked by reading that slice's plan.

## Handover checklist

- [x] Acceptance criteria · Evidence: all 8 criteria above carry a test name or a command result.
- [ ] Lint, type check, tests, build · Not verified for the build, because no build command is recorded and `next build` was not run. `npm run lint`, `npm run format:check`, `npx tsc --noEmit`, and both test suites pass.
- [x] Architecture, design system, API contract · Evidence: `review.md` is at Round 2 and `sh .claude/scripts/review-gate.sh . 2026-11-03-frontend-app-info` exits 0 with no open 🔴 finding.
- [x] Tests for new behavior · Evidence: `apps/frontend/src/app/page.test.tsx` holds 6 tests for the value, an error code, a failed request, a `null` body, `appInfo: null`, and a code named `constructor`. Two behaviors have no test, the `NEXT_PUBLIC_API_URL` branch and the document title, and `review.md` and `progress.md` record why.
- [x] Secrets · Evidence: `git check-ignore -v .env` matches `.gitignore:1`, and the change holds no key. `.env.example` has only the local development placeholders.
- [ ] Documentation · Deferred to `/b-knowledge`. The knowledge-base pages named below still describe the repository before this change.

## Decisions made without asking

- The plan's Base is `origin/main` after `2026-11-03-backend-app-info` merges, but pull request 1 for that slice is still open. Branch `feat/frontend-app-info` starts from `feat/backend-app-info` at `ac5417c`, because this slice edits `docker-compose.yml` and `.env.example`, which exist only there. After pull request 1 merges, rebase this branch onto `main` with `git rebase --onto main feat/backend-app-info`. Undo with `git switch feat/backend-app-info` and `git branch -D feat/frontend-app-info`.
- Pull request 1 was squash-merged into `main` as `f0b37e7`, so `ac5417c` is no longer an ancestor of `main`. At `/b-publish`, on the user's answer, the branch was rebased with `git rebase --onto origin/main ac5417c feat/frontend-app-info`, and `Started at` changed from `ac5417c` to `e23a1f6`, the `main` commit the work now sits on. Without that change `scope-check.sh` counted `.github/pull_request_template.md`, which came from `main`, as a change of this task. Undo by writing `ac5417cdec48c37b97d1fa991d94e4a3388ae0b1` again.
- `.env.example` sets `FRONTEND_ORIGIN=http://localhost:${FRONTEND_PORT}`, so the backend's allowed origin follows the frontend port. Without it, a changed `FRONTEND_PORT` would make CORS refuse the page. Undo by writing `FRONTEND_ORIGIN=http://localhost:3000` again.
- `NEXT_PUBLIC_API_URL` is set in `docker-compose.yml` from `BACKEND_PORT`, and `.env.example` does not list it, so the backend port stays the only place that holds it.
- npm runs in the `node:22-bookworm-slim` container, because the host has Node 24 and the plan pins Node 22. `package-lock.json` comes from that container, so it matches what `npm ci` does inside Compose.
- `@types/node` is pinned to major 22 so the types match the Node 22 runtime. The other packages keep the caret ranges that `npm install` wrote, and `package-lock.json` fixes the versions. Undo with `npm install --save-dev @types/node@latest`.
- `package.json` has `"type": "module"`, because Vite warned that `vitest.config.ts` was loaded as CommonJS. Undo by removing the line and renaming the config to `.mts`.
- `tsconfig.json` lists `.next/dev/types/**/*.ts` under `include`, because Next added it on the first `next dev` and its own reformatting broke `format:check`. `tsBuildInfoFile` points into `node_modules/.cache/`, because `tsc` otherwise wrote `tsconfig.tsbuildinfo` into the folder and `.next/` is root-owned.
- `format:check` is `prettier --check . "!.next"`, because Prettier read the generated `.next/` folder after the first `next dev` and failed 68 files. A `.prettierignore` would be the usual fix, but it is outside the plan's scope.
- The page text is English: "Schema version: ...", "The database is unavailable. Try again in a moment." and "Something went wrong. Try again in a moment." The plan does not name a language. Undo by editing the strings in `src/app/page.tsx` and `page.test.tsx`.
- `postQuery` falls back to `http://localhost:8000/graphql` when `NEXT_PUBLIC_API_URL` is unset, so `npm run dev` outside Compose still works. Undo by removing the `??` fallback.
- The doubt review returned 11 findings and 3 were fixed, each with a test that failed first: a JSON `null` body, `appInfo: null`, and an error code such as `constructor` that read a function from the message table. The page also had to stop reading `ERROR_MESSAGES` as an object, so it is a `Map` now. A second doubt round was not run.
- The document title is "AI Food Recommendation", the project name, in English like the rest of the page text. The plan names no title. Undo by editing the string in `src/app/layout.tsx`.
- No `WATCHPACK_POLLING` is set. A changed string in `page.tsx` reached the open page without a container restart, so the plan's fallback was not needed.

## Knowledge base updates

All of these are deferred to `/b-knowledge`. Nothing was applied in this run.

1. `knowledge-base/CONVENTIONS.md`, heading "Where the formatter and linter config lives, and what runs it". The page says no config exists. The patch that `2026-11-03-backend-app-info/summary.md` proposes ends with "No frontend config exists yet", which is wrong once this slice merges. Proposed text for both slices: ``Source: `apps/backend/pyproject.toml`, tables `[tool.ruff]` and `[tool.mypy]`, and `apps/frontend/eslint.config.mjs` and `apps/frontend/.prettierrc.json`. Run `docker compose exec backend uv run ruff check`, `ruff format --check`, and `mypy app`, and `docker compose exec frontend npm run lint` and `npm run format:check`.``
2. `knowledge-base/ARCHITECTURE.md`, the line "No folder exists yet. The paths below are the agreed plan." Proposed text: `apps/frontend/src/app/` and `apps/frontend/src/lib/` exist, with `page.tsx` calling `postQuery` in `lib/graphql-client.ts`. The page holds no business logic.
3. `knowledge-base/TESTING.md`, the line "No test exists yet." Proposed text: ``Frontend tests live beside the code, such as `apps/frontend/src/app/page.test.tsx`, and run with Vitest and Testing Library through `docker compose exec frontend npm test`.``
4. `knowledge-base/operations/commands.md`. The `full suite` line holds the backend command only. Proposed text: add `docker compose exec frontend npm test` as the frontend suite, and `docker compose up` as the start command with ports 3000 and 8000. The lint lines belong to `2026-11-03-operations-commands`.
5. `knowledge-base/operations/setup.md`. Add `FRONTEND_PORT`, and the note that `FRONTEND_ORIGIN` follows it in `.env.example`. Add that the first start runs `npm ci` inside the container, so port 3000 resets connections until it finishes.

No broken pointer: `sh .claude/scripts/kb-pointer-check.sh .` printed nothing.

## Rollback

Two-way. Revert the merge commit. The backend slice keeps working alone.
