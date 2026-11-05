# Progress on 2026-11-03-frontend-typed-query

> [!SUCCESS] Complete
> Created `2026-11-04` · Updated `2026-11-05` · Started at `231dcc93db07612b0e88443b417d9358671f7047`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Add GraphQL Code Generator, its two plugins, and TanStack Query to `package.json`, with a `codegen` script. Update `package-lock.json`.
- [x] 2. `codegen.ts` reads the schema from `http://localhost:8000/graphql` and the documents in `src/graphql/`. Add `src/graphql/app-info.graphql`, then run codegen to write `src/gql/graphql.ts`.
- [x] 3. `src/app/providers.tsx` holds the `QueryClientProvider`, and `src/app/layout.tsx` wraps the page in it. `src/lib/graphql-client.ts` takes the generated type. `src/app/page.tsx` calls `useQuery`.
- [x] 4. Update `src/app/page.test.tsx` to render inside a fresh `QueryClient`.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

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

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

- `knowledge-base/CONVENTIONS.md:7` says the repository has no formatter or linter config. `apps/frontend/eslint.config.mjs` and `apps/frontend/.prettierrc.json` exist. Fix with `/b-knowledge conventions`.
- `knowledge-base/operations/commands.md` records no frontend command. This task adds `npm run codegen`, which needs the backend running and, inside Compose, `GRAPHQL_SCHEMA_URL=http://backend:8000/graphql`. Fix with `/b-knowledge operations`, or in `2026-11-03-operations-commands`.

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- `npm audit` reports 18 moderate advisories, up from 16 before this task. All are in dev dependencies, and `npm audit --omit=dev` reports 0. The two new ones are `@graphql-codegen/cli` and `graphql-config`, through `minimatch`.
- `npm ci` warns that `eslint@9.39.5` is no longer supported.
- `npm run codegen` inside the `frontend` container writes `src/gql/` owned by root, because the container runs as root on a bind mount. Each rerun needs the `chown` above, or the service needs a `user:` entry in `docker-compose.yml`.
- `graphql-client.ts:20` reads only `errors[0]`. When the first error has no code and a later one does, the page shows the generic message.
- The host's `apps/frontend/node_modules` does not hold the new packages. Compose keeps `node_modules` in an anonymous volume, so `npm test`, `tsc`, and `eslint` run only inside the container.
- The page's `APP_INFO_QUERY` string repeats `src/graphql/app-info.graphql` by hand, which is the cost Option A names. The test `sends the AppInfo document that codegen typed` fails when the two drift.

## Blocked on
<!-- Questions waiting on the user or the client. -->
