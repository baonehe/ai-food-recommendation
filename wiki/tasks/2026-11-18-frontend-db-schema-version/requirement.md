# frontend-db-schema-version

> [!SUCCESS] Agreed
> Created `2026-11-18` · Updated `2026-11-18` · Kind `refactor` · Risk `low`

## What the client asked for

Backend đã đổi tên field GraphQL AppInfo.schemaVersion thành dbSchemaVersion (commit 05943f6). Cập nhật frontend dùng tên mới: query trong src/graphql/app-info.graphql và page.tsx, sinh lại src/gql/graphql.ts bằng npm run codegen, sửa test.

## What this actually means

Commit `05943f6` renamed the backend field, so the frontend query for `appInfo.schemaVersion` now gets `BAD_REQUEST`. The `AppInfo` document in `apps/frontend/src/graphql/app-info.graphql` and `APP_INFO_QUERY` in `apps/frontend/src/app/page.tsx` will select `dbSchemaVersion`. `page.tsx` will read `data.appInfo.dbSchemaVersion`, and its `State` field and local variable will be named `dbSchemaVersion`. `npm run codegen` will regenerate `apps/frontend/src/gql/graphql.ts` against a local backend running this branch. The tests in `page.test.tsx` will mock the new name. The page will still show `Schema version: <value>`.

## Acceptance criteria

- [ ] `app-info.graphql` and `APP_INFO_QUERY` in `page.tsx` select `dbSchemaVersion`, and the existing test that compares the sent query with `app-info.graphql` passes.
- [ ] `src/gql/graphql.ts` comes from `npm run codegen` run against a backend on this branch. It has `dbSchemaVersion: Scalars["String"]["output"]` on `AppInfo` and `AppInfoQuery = { appInfo: { dbSchemaVersion: string } }`.
- [ ] `grep -rnw schemaVersion apps/frontend/src --exclude=page.test.tsx` prints nothing, and in `page.test.tsx` only the test for the old field name names `schemaVersion`.
- [ ] A test mocks `{ data: { appInfo: { dbSchemaVersion: "1" } } }` and the page shows `Schema version: 1`.
- [ ] A test mocks `{ data: { appInfo: { schemaVersion: "1" } } }` and the page shows the alert `Something went wrong`.
- [ ] `npm test`, `npm run lint`, and `npm run format:check` in `apps/frontend` all pass.
- [ ] With the backend and frontend both running locally, the page shows `Schema version: ` followed by the `value` of the `schema_version` row in `app_meta`.

## Out of scope

- Any backend change, including a deprecated `schemaVersion` alias.
- Changing the visible text `Schema version:`.
- Renaming the `appInfo` query key or the `AppInfo` operation name.

## Open questions

None.

## Questions asked

- Who asked, and what problem? Answer: the developer, because commit `05943f6` renamed the backend field and the old frontend query now gets `BAD_REQUEST`. Source: the request, commit `05943f6`, and `2026-11-18-rename-db-schema-version/requirement.md`.
- Which files change? Answer: `app-info.graphql`, `page.tsx`, `gql/graphql.ts` through `npm run codegen`, and `page.test.tsx`. Source: the request and a grep of `apps/frontend/src`.
- Q1: Keep the visible text `Schema version:`? Answer: yes, keep it. Accepted with `yes`.
- Q2: Rename the `State` field and local variable in `page.tsx` to `dbSchemaVersion`? Answer: yes. Accepted with `yes`.
- Q3: How is `graphql.ts` generated? Answer: run the backend locally on this branch, then `npm run codegen`. If the backend cannot start, stop and report, and never edit `graphql.ts` by hand. Accepted with `yes`.
- Q4: Add a test that a response with only the old name `schemaVersion` shows the generic alert? Answer: yes. Accepted with `yes`.
- Q5: Any deadline or constraint? Answer: none. Accepted with `yes`.
- Q6: Criterion 3 grepped the whole of `apps/frontend/src`, which the old-name test from Q4 would always fail. Which gives way? Answer: narrow criterion 3 to exclude `page.test.tsx`, where only the old-name test may name `schemaVersion`. Raised by the plan critique in `/baozi-plan`. Accepted with `yes`.

## Recorded rules checked

None from `domain/`, because `knowledge-base/domain/` does not exist. `decisions/2026-11-03-use-graphql.md` says the frontend gets its types from GraphQL Code Generator, which matches regenerating `graphql.ts` instead of editing it by hand. No conflict.

On hold: old test task
