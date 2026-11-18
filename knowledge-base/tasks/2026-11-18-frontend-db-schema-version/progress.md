# Progress on frontend-db-schema-version

> [!NOTE] In progress
> Created `2026-11-18` · Updated `2026-11-18` · Started at `2be8f0e5bd79e7918ac8e0aed24a6e96d916e3c3`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /baozi-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. In `page.test.tsx`, change every `{ appInfo: { schemaVersion: "1" } }` mock to `dbSchemaVersion`. Add the test `shows a generic message when appInfo holds only the old schemaVersion field`, which mocks `{ data: { appInfo: { schemaVersion: "1" } } }` and expects the alert `Something went wrong`. Run `docker compose exec frontend npm test -- src/app/page.test.tsx` and record the red run. The value tests fail because the page still reads `schemaVersion`, and the new test fails because the page shows `Schema version: 1`.
- [x] 2. In `app-info.graphql` and `APP_INFO_QUERY` in `page.tsx`, select `dbSchemaVersion`. In `page.tsx`, read `result.data.appInfo?.dbSchemaVersion` and rename the `State` field and the local variable to `dbSchemaVersion`. The page test file passes.
- [x] 3. With the backend container running this branch, run `docker compose exec -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`, then `docker compose exec frontend chown -R 1000:1000 src/gql`. `src/gql/graphql.ts` now has `dbSchemaVersion: Scalars["String"]["output"];` on `AppInfo` and `AppInfoQuery = { appInfo: { dbSchemaVersion: string } };`. If the backend does not start, stop and report, and do not edit `graphql.ts` by hand.
- [x] 4. Run `docker compose exec frontend npm test`, `npm run lint`, `npm run format:check`, and `npx tsc --noEmit` in the `frontend` container, and `grep -rnw schemaVersion apps/frontend/src --exclude=page.test.tsx`, which must print nothing. `grep -nw schemaVersion apps/frontend/src/app/page.test.tsx` must print only lines of the old-name test from step 1.
- [x] 5. With `docker compose up` running, open `http://localhost:3000` and compare the shown `Schema version:` value with `SELECT value FROM app_meta WHERE key = 'schema_version'` in the `db` container.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See .claude/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and /baozi-handover copies it into the summary. -->

- Item 1's red run of `docker compose exec frontend npm test -- src/app/page.test.tsx` had 6 failures out of 15. Five value tests found the alert `Something went wrong` in place of `Schema version: 1`, and the old-name test found `Schema version: 1` in place of an alert. After item 2, all 15 passed.
- Codegen in item 3 also wrote `health`, `serverDate`, `serverTime`, and `serverWeekday` on `Query` in `src/gql/graphql.ts`. Earlier tasks added these backend fields and did not rerun codegen. They were kept, because removing them by hand would edit generated code, which Q3 rules out. Undo by running codegen against a backend without them.
- `npm run format:check` failed after item 1, because five mocks grew past Prettier's line width. `npx prettier --write src/app/page.test.tsx` in the `frontend` container reformatted them, and the check then passed. Undo by reverting the formatting in that file.
- Item 5 ran against the published ports in `.env`, `http://localhost:1001` for the frontend and `1011` for the backend, in place of the plan's `http://localhost:3000`. Orca's built-in browser rendered `Schema version: 1`, and `SELECT value FROM app_meta WHERE key = 'schema_version'` returned `1`. A direct `POST` of `{ appInfo { dbSchemaVersion } }` to the backend returned `{"data":{"appInfo":{"dbSchemaVersion":"1"}}}`.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /baozi-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- `src/gql/graphql.ts` fell behind the backend schema for four fields before this task, which is the staleness risk `2026-11-03-frontend-typed-query` named. No check catches a stale generated file yet.
- The live check cannot tell the new field from the old one by value alone, because the database value and every test mock are both `1`. The proof that the page uses the new name is that the backend rejects `schemaVersion` with `BAD_REQUEST`, and the page rendered a value, not the alert.
- The simplify pass ran on `git diff HEAD -- apps/frontend`, the uncommitted change, in place of `20812b8..HEAD`. That committed range holds the backend task and the Baozi upgrade. It replaced six copies of the success mock in `page.test.tsx` with one `APP_INFO_RESPONSE` fixture typed `satisfies { data: AppInfoQuery }`, so `tsc` flags the fixture after the next field rename.
- Simplify skipped a neutral `State` field name in `page.tsx`, because Q2 of the requirement chose `dbSchemaVersion`.
- Simplify skipped generating a typed `AppInfoDocument` to remove the second copy of the query text in `page.tsx:8`. It needs `codegen.ts` and `package.json`, outside this scope. The test `sends the AppInfo document that codegen typed` catches drift between the two copies.
- Simplify skipped rewriting the old-name test as a validation-error response, because Q4 asks for a mock that holds only `schemaVersion`.

## Blocked on
<!-- Questions waiting on the user or the client. -->
