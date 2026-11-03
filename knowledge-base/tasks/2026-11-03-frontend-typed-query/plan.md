# Plan for frontend-typed-query

> [!SUCCESS] Approved
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature` · Requirement `3604209895 2337`

## Options considered

The data shape is the generated `AppInfoQuery` type, which holds `appInfo.schemaVersion`.

### Option A: `typescript and typescript-operations plugins into one file`

Codegen writes types only, into `src/gql/graphql.ts`, and the existing fetch client takes the query string and the generated type. The cost is that the query string and its type are linked by hand in one place.

### Option B: `the client preset`

Codegen writes a typed `graphql()` function and several helper files. The cost is four generated files in place of one, and a fragment-masking layer this project has no use for yet.

### Recommendation

Option A, because one generated file is enough for one query and keeps the slice small.

## Breakdown

1. Add GraphQL Code Generator, its two plugins, and TanStack Query to `package.json`, with a `codegen` script. Update `package-lock.json`.
2. `codegen.ts` reads the schema from `http://localhost:8000/graphql` and the documents in `src/graphql/`. Add `src/graphql/app-info.graphql`, then run codegen to write `src/gql/graphql.ts`.
3. `src/app/providers.tsx` holds the `QueryClientProvider`, and `src/app/layout.tsx` wraps the page in it. `src/lib/graphql-client.ts` takes the generated type. `src/app/page.tsx` calls `useQuery`.
4. Update `src/app/page.test.tsx` to render inside a fresh `QueryClient`.

## Files to touch

<!-- scope:begin -->
- apps/frontend/package.json
- apps/frontend/package-lock.json
- apps/frontend/codegen.ts
- apps/frontend/src/graphql/app-info.graphql
- apps/frontend/src/gql/graphql.ts
- apps/frontend/src/lib/graphql-client.ts
- apps/frontend/src/app/providers.tsx
- apps/frontend/src/app/layout.tsx
- apps/frontend/src/app/page.tsx
- apps/frontend/src/app/page.test.tsx
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/lib/graphql-client.ts` and `apps/frontend/src/app/page.test.tsx` from `2026-11-03-frontend-app-info`: the error-code handling and the mocked fetch setup stay the same.

## Blast radius

None: the only reader of `graphql-client.ts` and `page.tsx` is the page and its test, both in this scope.

## Answered up front

- Unused code: delete
- Tests: `docker compose exec frontend npm test`
- Base: `origin/main` after `2026-11-03-frontend-app-info` merges
- Questions the build may raise: None: codegen reads a running backend, which Compose starts.

## Test seams

- `src/app/page.test.tsx` renders the page inside a `QueryClient` with a mocked fetch. It catches the value and error rendering through TanStack Query. It misses a schema change that would make the generated type stale.
- `npx tsc --noEmit` catches a page that no longer matches the generated type.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Agents

## Why one task

Within limit: 10 files, limit 15.

## Risks

- The generated file goes stale when the backend schema changes and nobody reruns codegen. CI does not exist yet to catch it.

## Rollback

Revert the merge commit. The page falls back to the plain fetch from the previous slice.
