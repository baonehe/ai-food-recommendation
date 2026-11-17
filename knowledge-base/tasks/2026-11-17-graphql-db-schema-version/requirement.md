# graphql-db-schema-version

> [!SUCCESS] Agreed
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk ``

## What the client asked for

rename the GraphQL field appInfo.schemaVersion to dbSchemaVersion in the backend. Change only files under apps/backend.

## What this actually means

The field `schemaVersion` of the GraphQL type `AppInfo` in `apps/backend/app/graphql/schema.py` becomes `dbSchemaVersion: String!`, and `schemaVersion` no longer exists. It returns the `schema_version` row of `app_meta`, the same value `schemaVersion` returns today. A query that selects `schemaVersion` gets a `BAD_REQUEST` error. The frontend page at `apps/frontend/src/app/page.tsx:8` and the setup check in `knowledge-base/operations/setup.md:29` still query `schemaVersion`, so both fail until a later task changes them, and the user accepts that. The service `get_schema_version`, the key `SCHEMA_VERSION_KEY`, and the `schema_version` row keep their names, so no migration runs. The tests stay in `apps/backend/tests/test_app_info.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ appInfo { dbSchemaVersion } }` returns HTTP 200 with no `errors`, and `data.appInfo.dbSchemaVersion` equals the `value` of the `schema_version` row in `app_meta`.
- [ ] `POST /graphql` with the query `{ appInfo { schemaVersion } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the query `{ appInfo { dbSchemaVersion } }` returns `data` as `null`, `errors[].extensions.code` equal to `DATABASE_UNAVAILABLE`, and no password or host from the URL.
- [ ] Every test in `apps/backend/tests/test_app_info.py` queries `dbSchemaVersion` where it queried `schemaVersion`, and the whole backend suite passes.
- [ ] `git diff --name-only` against the base branch lists only paths under `apps/backend/`, apart from this task's folder.

## Out of scope

- Any frontend change: `apps/frontend/src/app/page.tsx`, `apps/frontend/src/graphql/app-info.graphql`, `apps/frontend/src/app/page.test.tsx`, and a GraphQL Code Generator rerun that would update `apps/frontend/src/gql/graphql.ts`. Until a later task changes them, `http://localhost:3000` shows "Something went wrong. Try again in a moment.", and the frontend tests still pass because they mock `fetch`.
- `knowledge-base/operations/setup.md`, whose check query fails after this change. `/baozi-handover` may propose a patch for the user to approve.
- Keeping `schemaVersion` as a deprecated field.
- Renaming `get_schema_version`, `SCHEMA_VERSION_KEY`, or the `schema_version` row of `app_meta`, and any Alembic migration.
- Any other field of `Query`.

## Open questions

None.

## Questions asked

- Q1: Pure rename, or keep `schemaVersion` as a deprecated field next to `dbSchemaVersion`? Answer: pure rename. `schemaVersion` is removed, and the frontend page and the setup check fail until a later task changes them. The user chose this over the recommended deprecated field.
- Q2: Do the service, its key constant, and the database row get renamed too? Answer: no. Only the GraphQL field changes. `get_schema_version`, `SCHEMA_VERSION_KEY`, and the `schema_version` row keep their names, so no migration runs.
- Q3: What does done look like? Answer: the five acceptance criteria above, checked by the tests in `apps/backend/tests/test_app_info.py` and a `git diff --name-only` against the base branch.
- Q4: What is not included? Answer: the five items under Out of scope.
- Q5: Who asked, for what, and is there a deadline or constraint? Answer: the project owner, so the field name says the value is the database schema version and not the app version that `appVersion` returns. The one constraint is that only files under `apps/backend` change. No deadline.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a renamed field on `AppInfo` is consistent with it. `knowledge-base/CONVENTIONS.md:47` requires a code in `errors[].extensions.code` for every error, and the old field name answers `BAD_REQUEST` through `CodedErrors`. `DECLINED.md` does not exist.
