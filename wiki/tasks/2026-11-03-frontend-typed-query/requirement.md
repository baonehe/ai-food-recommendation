# frontend-typed-query

> [!SUCCESS] Agreed
> Created `2026-11-03` · Updated `2026-11-03` · Kind `feature`

<!-- Status: Draft while any question below is open · Agreed once the client has
     confirmed the acceptance criteria, written `> [!SUCCESS] Agreed`.
     requirement-gate.sh refuses to plan anything else. Set Updated whenever
     this file changes.
     Kind: the playbook /b-task picked, such as feature, fix, or refactor.
     /b-plan copies it into plan.md. -->

Blocked by: 2026-11-03-frontend-app-info

## What the client asked for

walking skeleton: apps/frontend Next.js and apps/backend FastAPI run together with Docker Compose

This is slice 3 of 4 of `2026-11-03-walking-skeleton`.

## What this actually means

The home page gets its `appInfo` type from GraphQL Code Generator and fetches through TanStack Query. The page still shows the schema version, or an error message when the query fails.

## Acceptance criteria

- [ ] `npm run codegen` in `apps/frontend/`, with the backend running, writes `src/gql/graphql.ts` from the backend schema and the document `src/graphql/app-info.graphql`.
- [ ] `page.tsx` uses the generated type for `appInfo`, with no hand-written type for the response.
- [ ] The page fetches `appInfo` through TanStack Query, under a `QueryClientProvider` in the root layout.
- [ ] `http://localhost:3000` still shows the `schema_version` value, and still shows an error message when the response holds `errors`.
- [ ] `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` pass in `apps/frontend/`.
- [ ] `apps/frontend/src/app/page.test.tsx` passes, with a value case and an error case.

## Out of scope

- A CI check that the generated file matches the schema, which belongs to the CI task
- Everything listed under Out of scope in `2026-11-03-walking-skeleton`

## Open questions

## Questions asked

- Q1 to Q8 of `2026-11-03-walking-skeleton`, with the answers recorded there. Source: `knowledge-base/tasks/2026-11-03-walking-skeleton/requirement.md`.
- How should the 48-file task split? Answer pending in the `/b-tickets` approval.

## Recorded rules checked

- None: `knowledge-base/` has no `domain/` page yet.
- `knowledge-base/decisions/2026-11-03-use-graphql.md`: the frontend calls GraphQL through TanStack Query with types from GraphQL Code Generator. This slice is that decision.
