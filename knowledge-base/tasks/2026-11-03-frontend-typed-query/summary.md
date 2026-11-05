# Summary of 2026-11-03-frontend-typed-query

> [!NOTE] Draft
> Created `2026-11-05` · Updated `2026-11-05`

<!-- Status: Draft until the PR is merged · Merged once it is. Set Updated
     whenever this file changes. -->

## What changed

The home page now types `appInfo` with `AppInfoQuery`, which GraphQL Code Generator writes to `src/gql/graphql.ts` from the backend schema and `src/graphql/app-info.graphql`. `page.tsx` fetches through TanStack Query, and `layout.tsx` wraps the page in a `QueryClientProvider` held by the new `providers.tsx`. The existing `postQuery` client is unchanged, so the error-code handling from `2026-11-03-frontend-app-info` stays as it was. Option A of the plan was chosen: codegen writes types only, which gives one generated file for one query.

```text
apps/frontend/
├── codegen.ts                  new: schema URL, documents, typescript + typescript-operations
├── package.json                codegen script, @tanstack/react-query, codegen packages, graphql
├── package-lock.json           regenerated
└── src/
    ├── graphql/app-info.graphql   new: the AppInfo document
    ├── gql/graphql.ts             new: generated, holds AppInfoQuery
    └── app/
        ├── providers.tsx          new: QueryClientProvider
        ├── layout.tsx             wraps children in Providers
        ├── page.tsx               useQuery with postQuery<AppInfoQuery>
        └── page.test.tsx          11 tests, rendered inside a fresh QueryClient
```

Read these closely:

- `page.tsx`: `staleTime: Infinity` keeps the page at one fetch per load. Without it, a refetch on window focus replaces a shown schema version with the generic message when the backend is down, because `postQuery` returns failures as data.
- `codegen.ts`: it reads the schema URL from `GRAPHQL_SCHEMA_URL`, falls back to `http://localhost:8000/graphql`, and runs `prettier --write` on the generated file.
- `page.tsx` repeats the AppInfo document as a string, which Option A accepts. The test `sends the AppInfo document that codegen typed` fails when it drifts from `app-info.graphql`.

## Why

The home page needs its response type from the backend schema, so a schema change shows up as a type error and not as a wrong value on screen. This is slice 3 of 4 of `2026-11-03-walking-skeleton` and applies `knowledge-base/decisions/2026-11-03-use-graphql.md`.

## Acceptance criteria

- [x] `npm run codegen` in `apps/frontend/`, with the backend running, writes `src/gql/graphql.ts` from the backend schema and the document `src/graphql/app-info.graphql`. · Evidence: `src/gql/graphql.ts:32` holds `export type AppInfoQuery = { appInfo: { schemaVersion: string } };`, and `progress.md` records the run `docker compose exec -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`. This run did not rerun codegen.
- [x] `page.tsx` uses the generated type for `appInfo`, with no hand-written type for the response. · Evidence: `page.tsx:5` imports `AppInfoQuery` from `../gql/graphql`, and `docker compose exec -T frontend npx tsc --noEmit` exited 0. `progress.md` records that a `schemaVersion` changed to `number` in the generated file fails `tsc` with `TS2322`.
- [x] The page fetches `appInfo` through TanStack Query, under a `QueryClientProvider` in the root layout. · Evidence: `page.tsx:39` calls `useQuery`, `layout.tsx` renders `<Providers>`, and `providers.tsx` holds the `QueryClientProvider`. The test `renders the schema version under the app's Providers` covers the provider.
- [x] `http://localhost:3000` still shows the `schema_version` value, and still shows an error message when the response holds `errors`. · Evidence: tests `shows the schema version that appInfo returns` and `shows a message written from the error code and no raw error text` pass with a mocked fetch. Not observed on the running app: `db` is stopped, so the backend answers `DATABASE_UNAVAILABLE`. See Open items.
- [x] `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` pass in `apps/frontend/`. · Evidence: `docker compose exec -T frontend npm run lint` exit 0, `npm run format:check` printed "All matched files use Prettier code style!", `npx tsc --noEmit` exit 0.
- [x] `apps/frontend/src/app/page.test.tsx` passes, with a value case and an error case. · Evidence: `docker compose exec -T frontend npm test` printed `Tests 11 passed (11)`, with the value case `shows the schema version that appInfo returns` and the error case `shows a message written from the error code and no raw error text`.

## Tests

Command from `plan.md` under **Answered up front**: `docker compose exec frontend npm test`. Result: 11 passed, 0 failed, in `src/app/page.test.tsx`.

Command recorded in `knowledge-base/operations/commands.md` as the full suite: `docker compose exec backend uv run pytest`. Result: 5 failed, 4 passed. The 5 failures are the tests in `tests/test_app_info.py` that open a database connection, and each stops with `failed to resolve host 'db'`. The Compose `db` container is stopped on purpose because another project uses its port, and it was not started. The diff touches no file under `apps/backend/`. The backend suite was not run against a live database.

Not tested:

- `next build`, because the plan and the report do not name it and no run produced evidence.
- The success path against the real backend and database, because `db` is stopped.
- The page in a browser, because the `mcp__chrome-devtools__*` tools are not live in this session.
- `layout.tsx` in a unit test, because jsdom cannot render `<html>` inside a container. The test under `Providers` covers the provider instead.
- A match between `src/gql/graphql.ts` and the current schema. The CI check for it is out of scope for this task.

## Evidence

None recorded.

## Merge danger

None: the only reader of `graphql-client.ts` and `page.tsx` is the page and its test, both in this scope.

## Handover checklist

- [x] Acceptance criteria · Evidence: six criteria ticked above. Criterion 4 rests on mocked-fetch tests, not on the running app.
- [ ] Lint, type check, tests, build · Not verified: lint, `tsc`, and the 11 frontend tests pass, but no `next build` ran, and the backend suite fails 5 of 9 with `db` stopped.
- [x] Architecture, design system, API contract · Evidence: `sh .claude/scripts/review-gate.sh . 2026-11-03-frontend-typed-query` exited 0, and `review.md` is Cleared with no open 🔴 finding.
- [x] Tests for new behavior · Evidence: 11 tests in `page.test.tsx`, including `fetches appInfo once when two pages share a query client` and `renders the schema version under the app's Providers`.
- [x] Secrets · Evidence: `git status` lists no `.env` file, and a search of `codegen.ts`, `src/`, and `package.json` for `api_key`, `secret`, `password`, and `sk-` patterns found nothing.
- [ ] Documentation · Not verified: README, API docs, and ADRs are not updated. The patches under Knowledge base updates are deferred to `/b-knowledge`.

## Decisions made without asking

- Item 1 adds `graphql` as a dev dependency. `@graphql-codegen/cli` 7.4.6 lists it as a peer dependency and cannot load without it. Undo by removing it from `package.json`.
- `codegen.ts` reads the schema URL from `GRAPHQL_SCHEMA_URL` and falls back to the plan's `http://localhost:8000/graphql`. Inside the Compose `frontend` container, `localhost` is the container itself, so codegen ran as `docker compose exec -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`. Undo by writing the URL inline.
- `codegen.ts` runs `prettier --write` on the generated file through the `afterAllFileWrite` hook, so `npm run format:check` passes without an ignore entry. Undo by removing the hook and ignoring `src/gql/` in Prettier.
- Item 1 and item 2 are configuration and generated code, so their red step was a command. `npm run codegen` failed with `Missing script: "codegen"`, then with `ENOENT ... codegen.ts`, and passed after each item.
- Item 4's test changes were written first, as item 3's red tests. `sends the AppInfo document that codegen typed` failed because the page sent `{ appInfo { schemaVersion } }`. `fetches appInfo once when two pages share a query client` failed with 2 fetch calls.
- `graphql-client.ts` stays unchanged. Its generic `postQuery<T>` already takes `AppInfoQuery`, so the page passes the generated type there.
- `queryFn` returns `postQuery`'s result, which never throws. TanStack Query therefore does not retry, and an error shows as soon as the response arrives, as before this task. Undo by throwing on `{ code }` and reading `error` from `useQuery`.
- The page keeps its runtime check for `appInfo: null`, although `AppInfoQuery` types `appInfo` as non-null, because a test from `2026-11-03-frontend-app-info` requires it. The check is `schemaVersion == null`, with no `unknown` annotation, so the generated type reaches the rendered value. With `schemaVersion` changed to `number` in `src/gql/graphql.ts`, the old code passed `tsc` and the new code fails with `TS2322`. Codegen then restored the file.
- The adversarial review of item 3 found that TanStack Query's default refetch on window focus could replace a shown schema version with the generic message when the backend was down, because `postQuery` resolves its failures as data. The test `keeps the schema version when the window regains focus and the backend is down` failed on that, and `staleTime: Infinity` fixed it. The page now fetches once per load, as before this task. Undo by removing `staleTime`.
- The same review led to two more tests. `shows Loading... while the request is pending` covers the loading text. `renders the schema version under the app's Providers` fails when `Providers` loses its `QueryClientProvider`. `layout.tsx` has no unit test, because jsdom cannot render `<html>` inside a container.
- A headless Chromium run against `http://localhost:3000`, after `docker compose restart frontend` ran `npm ci` on the new lockfile, showed `Schema version: 1`, the title, and the `DATABASE_UNAVAILABLE` message with the GraphQL route mocked. It logged no console errors.
- Review findings left as they are. The page reads only `data`, so a `queryFn` that rejects would show "Loading..." forever. `postQuery` catches every error, and `shows a generic message when the request itself fails` covers that. `useState` holds the `QueryClient` with no Suspense boundary, which TanStack's App Router guide warns about only when something suspends, and nothing does. `queryFn` ignores the abort `signal`, because `postQuery` takes none.
- Codegen inside the container wrote `src/gql/` as root. `docker compose exec frontend chown -R 1000:1000 src/gql` gave it back to the host user.

## Knowledge base updates

All deferred to `/b-knowledge`. Nothing was applied. `sh .claude/scripts/kb-pointer-check.sh .` printed no broken pointer.

1. Deferred. `knowledge-base/CONVENTIONS.md`, section "Where the formatter and linter config lives, and what runs it", lines 7 and 9 are wrong. Replace both with:

       Source: `apps/frontend/eslint.config.mjs`, `apps/frontend/.prettierrc.json`

       ESLint and Prettier run from `apps/frontend/` with `npm run lint` and `npm run format:check`. No backend formatter or linter config exists yet, and nothing runs either frontend command in CI. Replace this line when GitHub Actions and the backend config land.

2. Deferred. `knowledge-base/operations/commands.md` records no frontend command, and its "full suite" and "lint" sections say no test or linter exists. Propose these lines, in the section each belongs to, with `/b-knowledge operations` choosing the place for the codegen line:

       frontend full suite: docker compose exec frontend npm test
       frontend lint check: docker compose exec frontend npm run lint
       frontend format check: docker compose exec frontend npm run format:check
       frontend type check: docker compose exec frontend npx tsc --noEmit
       codegen: docker compose exec -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen
       after codegen: docker compose exec frontend chown -R 1000:1000 src/gql

   Codegen needs the backend running. It writes `src/gql/` as root inside the container, which the `chown` line reverses.

## Rollback

Two-way. Revert the merge commit. The page falls back to the plain fetch from the previous slice.

## Deployment

1. Run `npm ci` in `apps/frontend/`, because `package.json` and `package-lock.json` gained `@tanstack/react-query`, three `@graphql-codegen` packages, and `graphql`. In Compose, `node_modules` lives in an anonymous volume, and `progress.md` records that a `frontend` restart ran `npm ci` on the new lockfile.
2. No new environment variable is required to run the app. `GRAPHQL_SCHEMA_URL` is read only by `npm run codegen`, and it defaults to `http://localhost:8000/graphql`.

## Open items

- Danger: the generated `src/gql/graphql.ts` goes stale when the backend schema changes and nobody reruns `npm run codegen`. No CI check exists yet to catch it, and it is out of scope here.
- Danger: `graphql-client.ts:20` reads only `errors[0]`. When the first error has no code and a later one does, the page shows the generic message. The line predates this task.
- Test Result: the success path and the error path were not observed on the running app at `http://localhost:3000`. `db` is stopped on purpose, and the browser tools are not live here. Run `/b-test` again once `db` runs and a browser tool is available.
- Test Result: `docker compose exec backend uv run pytest` fails 5 of 9 tests because `db` is stopped. The diff touches no backend file. Run it again once `db` runs.
- Test Result: no `next build` ran, so the Handover row "Lint, type check, tests, build" is Not verified.
- Test Result: the Handover row "Documentation" is Not verified until `/b-knowledge` applies the two deferred patches.
- Test Result: `npm run codegen` was not rerun in this run, so the match between `src/gql/graphql.ts` and the current schema was not rechecked.
