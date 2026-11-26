# Summary of 2026-11-03-frontend-typed-query

> [!NOTE] Draft
> Created `2026-11-05` · Updated `2026-11-05`

<!-- Status: Draft until the PR is merged · Merged once it is. Set Updated
     whenever this file changes. -->

## What changed

The home page now types `appInfo` with `AppInfoQuery`, which GraphQL Code Generator writes to `src/gql/graphql.ts` from the backend schema and `src/graphql/app-info.graphql`. `page.tsx` fetches through TanStack Query, and `layout.tsx` wraps the page in a `QueryClientProvider` held by the new `providers.tsx`. Option A of the plan was chosen: codegen writes types only, which gives one generated file for one query.

After PR #11 the task was reopened and `postQuery` in `graphql-client.ts` changed in three ways. It reads only `NEXT_PUBLIC_API_URL` on each call, with no fallback URL, which is the user's decision. It returns `{ code: "API_URL_NOT_SET" }` without calling `fetch` when the variable is unset or empty. It aborts the request after 10 seconds and returns `NETWORK_ERROR`, so a backend that accepts the connection and never answers no longer leaves the page on "Loading...".

```text
apps/frontend/
├── codegen.ts                  new: schema URL, documents, typescript + typescript-operations
├── package.json                codegen script, @tanstack/react-query, codegen packages, graphql
├── package-lock.json           regenerated
└── src/
    ├── graphql/app-info.graphql   new: the AppInfo document
    ├── gql/graphql.ts             new: generated, holds AppInfoQuery
    ├── lib/graphql-client.ts      NEXT_PUBLIC_API_URL only, API_URL_NOT_SET, 10 second abort
    └── app/
        ├── providers.tsx          new: QueryClientProvider
        ├── layout.tsx             wraps children in Providers
        ├── page.tsx               useQuery with postQuery<AppInfoQuery>
        └── page.test.tsx          14 tests, rendered inside a fresh QueryClient
```

Read these closely:

- `graphql-client.ts`: the URL is read inside `postQuery`, not at module load, so a test can change it with `vi.stubEnv`. `REQUEST_TIMEOUT_MS` is 10 seconds, and the `finally` block clears the timer. The abort also cancels `response.json()`.
- `page.tsx`: `staleTime: Infinity` keeps the page at one fetch per load. Without it, a refetch on window focus replaces a shown schema version with the generic message when the backend is down, because `postQuery` returns failures as data.
- `codegen.ts`: it reads the schema URL from `GRAPHQL_SCHEMA_URL`, falls back to `http://localhost:8000/graphql`, and runs `prettier --write` on the generated file. This fallback is separate from the one removed in `graphql-client.ts`.
- `page.tsx` repeats the AppInfo document as a string, which Option A accepts. The test `sends the AppInfo document that codegen typed` fails when it drifts from `app-info.graphql`.

## Why

The home page needs its response type from the backend schema, so a schema change shows up as a type error and not as a wrong value on screen. This is slice 3 of 4 of `2026-11-03-walking-skeleton` and applies `knowledge-base/decisions/2026-11-03-use-graphql.md`.

## Acceptance criteria

- [x] `npm run codegen` in `apps/frontend/`, with the backend running, writes `src/gql/graphql.ts` from the backend schema and the document `src/graphql/app-info.graphql`. · Evidence: `src/gql/graphql.ts:32` holds `export type AppInfoQuery = { appInfo: { schemaVersion: string } };`, and `progress.md` records the run `docker compose exec -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`. This run did not rerun codegen.
- [x] `page.tsx` uses the generated type for `appInfo`, with no hand-written type for the response. · Evidence: `page.tsx:5` imports `AppInfoQuery` from `../gql/graphql`, and `docker compose exec -T frontend npx tsc --noEmit` exited 0 in this run. `progress.md` records that a `schemaVersion` changed to `number` in the generated file fails `tsc` with `TS2322`.
- [x] The page fetches `appInfo` through TanStack Query, under a `QueryClientProvider` in the root layout. · Evidence: `page.tsx:39` calls `useQuery`, `layout.tsx:14` renders `<Providers>`, and `providers.tsx:9` holds the `QueryClientProvider`. The test `renders the schema version under the app's Providers` covers the provider.
- [x] `http://localhost:3000` still shows the `schema_version` value, and still shows an error message when the response holds `errors`. · Evidence: tests `shows the schema version that appInfo returns` and `shows a message written from the error code and no raw error text` pass. The `test-report.md` browser check, in headless Chromium against the running services, rendered `Schema version: 1` from the real backend and database, and rendered `The database is unavailable. Try again in a moment.` for a mocked `DATABASE_UNAVAILABLE` response. That check used the host ports 1001 and 1011, not port 3000.
- [x] `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` pass in `apps/frontend/`. · Evidence: `docker compose exec -T frontend npm run lint` exit 0, `npm run format:check` printed "All matched files use Prettier code style!", `npx tsc --noEmit` exit 0, all run in this session.
- [x] `apps/frontend/src/app/page.test.tsx` passes, with a value case and an error case. · Evidence: `docker compose exec -T frontend npm test` printed `Tests 14 passed (14)`, with the value case `shows the schema version that appInfo returns` and the error case `shows a message written from the error code and no raw error text`.

## Tests

Command from `plan.md` under **Answered up front**: `docker compose exec frontend npm test`, run as `docker compose exec -T frontend npm test`. Result: 14 passed, 0 failed, in `src/app/page.test.tsx`. The count rose from 11 at the first ship because of the reopened changes: the `NEXT_PUBLIC_API_URL` stub, the unset and empty cases from `test.each`, and the timeout test `shows a generic message when the backend accepts the request and never answers`.

Command recorded in `knowledge-base/operations/commands.md` as the full suite: `docker compose exec backend uv run pytest`, run as `docker compose exec -T backend uv run pytest`. Result: 9 passed, 0 failed, with `db` running. The diff touches no file under `apps/backend/`.

`test-report.md` also records a headless Chromium run. It covered the real success path, a mocked `DATABASE_UNAVAILABLE` error, and a GraphQL route that never answers, which showed the generic message 10.6 seconds after navigation. No Compose service was started, restarted, or recreated in this run.

Not tested:

- `next build`, because neither the plan nor the report names it and no run produced evidence.
- The unset `NEXT_PUBLIC_API_URL` case in a browser, because the container sets the variable. Two unit tests cover it.
- The 10 second boundary in a unit test. The timeout test advances the fake clock by 30 seconds, so it passes for any limit up to 30 seconds. Only the browser run shows the limit is 10 seconds.
- `layout.tsx` in a unit test, because jsdom cannot render `<html>` inside a container. The test under `Providers` covers the provider instead.
- A match between `src/gql/graphql.ts` and the current schema. The CI check for it is out of scope for this task.

## Evidence

None recorded.

## Merge danger

None: the only reader of `graphql-client.ts` and `page.tsx` is the page and its test, both in this scope.

## Handover checklist

- [x] Acceptance criteria · Evidence: six criteria ticked above. Criterion 4 rests on mocked-fetch tests and on a browser run against ports 1001 and 1011.
- [ ] Lint, type check, tests, build · Not verified: lint, `tsc`, the 14 frontend tests, and the 9 backend tests pass, but no `next build` ran.
- [x] Architecture, design system, API contract · Evidence: `sh .claude/scripts/review-gate.sh . 2026-11-03-frontend-typed-query` exited 0, and `review.md` is Cleared with its one 🔴 finding ticked.
- [x] Tests for new behavior · Evidence: 14 tests in `page.test.tsx`, including `shows a generic message and sends no request when NEXT_PUBLIC_API_URL is %s` for the unset and empty cases, and `shows a generic message when the backend accepts the request and never answers` for the timeout.
- [x] Secrets · Evidence: `git status --short` lists no `.env` file, and a search of `codegen.ts`, `src/`, and `package.json` for `api_key`, `secret`, `password`, and `sk-` found nothing.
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
- Follow-up after the user removed the `http://localhost:8000/graphql` fallback by hand. `graphql-client.ts` keeps that removal and adds no URL. The edit left `API_URL` typed `string | undefined` with no semicolon, which `fetch` rejects under `tsc`.
- `postQuery` now reads `process.env.NEXT_PUBLIC_API_URL` on each call, and returns `{ code: "API_URL_NOT_SET" }` without calling `fetch` when the value is unset or empty. The unset case follows the existing contract that `postQuery` never throws, and the page maps an unknown code to its generic message. A throw at module load would also break `next build` and every import of the file. An empty value is treated like an unset one, because `fetch("")` would post to the page's own URL. Undo by restoring a module-level `const` and a fallback.
- Reading the variable on each call is what lets a test change it with `vi.stubEnv`. Next inlines the literal `process.env.NEXT_PUBLIC_API_URL` at build time in either position.
- `page.test.tsx` stubs `NEXT_PUBLIC_API_URL` to `http://api.test/graphql` in `beforeEach` and asserts `fetch` received that value, so the test no longer depends on `BACKEND_PORT` or on the container's environment. This also covers the branch that `2026-11-03-frontend-app-info`'s review found untested. A new `test.each` covers the unset and empty cases. Red step: with the module-level constant, 3 tests failed, the value test with `http://localhost:1011/graphql` received and the two new ones with no `alert`. Green after the change, 13 of 13.
- Checks ran with `docker compose exec -T frontend` and no service was started, restarted, or recreated: `npm test` 13 passed, `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` all exited 0.
- Review round 2 found that `postQuery` sent `fetch` no abort signal, so a backend that accepted the connection and never answered left the page on "Loading..." with no message. `postQuery` now aborts the request after `REQUEST_TIMEOUT_MS` (10 seconds), clears the timer in a `finally` block, and returns `NETWORK_ERROR` through its existing catch. Undo by removing the controller, the timer, and the constant.
- The timer covers the body read as well as the response headers, because the abort signal also cancels `response.json()`. The timeout is 10 seconds because a healthy local query returns in milliseconds and no requirement names a value. Change the constant to tune it.
- The fix uses `AbortController` and `setTimeout` and not `AbortSignal.timeout`, so the test can fake the timer with `vi.useFakeTimers`.
- `graphql-client.ts` still reads only `process.env.NEXT_PUBLIC_API_URL` and adds no fallback URL, which keeps the user's earlier decision.
- Red step: `shows a generic message when the backend accepts the request and never answers` failed with no `alert` and "Loading..." on screen. Green after the change, 14 of 14. `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` exited 0, all through `docker compose exec -T frontend`, with no service started, restarted, or recreated.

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

3. Deferred. `knowledge-base/operations/setup.md` mentions no frontend environment variable. `NEXT_PUBLIC_API_URL` now has no default, and a search of the repository outside `knowledge-base/tasks/` finds it only in `docker-compose.yml:45` and in the frontend source. Propose this paragraph under "Which services this needs and how to get each running locally", with `/b-knowledge operations` choosing the place:

       Frontend environment: `NEXT_PUBLIC_API_URL` is the GraphQL endpoint the page posts to. It has no default. When it is unset or empty, the page shows its generic error message and sends no request. Compose sets it in `docker-compose.yml` to `http://localhost:${BACKEND_PORT}/graphql`. Outside Compose, set it before `npm run dev` and before `npm run build`, because Next inlines it at build time.

## Rollback

Two-way. Revert the merge commit. The page falls back to the plain fetch from the previous slice.

## Deployment

1. Run `npm ci` in `apps/frontend/`, because `package.json` and `package-lock.json` gained `@tanstack/react-query`, three `@graphql-codegen` packages, and `graphql`. In Compose, `node_modules` lives in an anonymous volume, and `progress.md` records that a `frontend` restart ran `npm ci` on the new lockfile.
2. Set `NEXT_PUBLIC_API_URL` to the GraphQL endpoint before `npm run dev` or `npm run build`. It has no fallback, and Next inlines it at build time. Compose already sets it at `docker-compose.yml:45`, and `.env.example` does not list it. Without it the page shows the generic error message and sends no request.
3. `GRAPHQL_SCHEMA_URL` is read only by `npm run codegen`, and it defaults to `http://localhost:8000/graphql`.

## Open items

- Danger: `NEXT_PUBLIC_API_URL` has no default and Next inlines it at build time, so a build or a `npm run dev` outside Compose without it shows "Something went wrong. Try again in a moment." with no console line and no request. `review.md` records this as an open 🟡 finding at `graphql-client.ts:12`.
- Danger: the generated `src/gql/graphql.ts` goes stale when the backend schema changes and nobody reruns `npm run codegen`. No CI check exists yet to catch it, and it is out of scope here.
- Danger: `graphql-client.ts:26` reads only `errors[0]`. When the first error has no code and a later one does, the page shows the generic message. The line predates this task.
- Test Result: the open 🟡 finding in `review.md` at `summary.md:122` said "No new environment variable is required". This summary corrects it under Deployment, and `review.md` shows the finding unticked until `/b-review` runs again.
- Test Result: the open 🟡 finding in `review.md` at `page.test.tsx:124` stands. The timeout test advances the fake clock by 30 seconds, so the 10 second boundary is tested only by the browser run.
- Test Result: no `next build` ran, so the Handover row "Lint, type check, tests, build" is Not verified.
- Test Result: the unset `NEXT_PUBLIC_API_URL` case was not driven in a browser. Two unit tests cover it.
- Test Result: the Handover row "Documentation" is Not verified until `/b-knowledge` applies the three deferred patches.
- Test Result: `npm run codegen` was not rerun in this run, so the match between `src/gql/graphql.ts` and the current schema was not rechecked.
