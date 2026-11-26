# rename-db-schema-version

> [!SUCCESS] Agreed
> Created `2026-11-18` · Updated `2026-11-18` · Kind `feature` · Risk `low`

## What the client asked for

Đổi tên field GraphQL `AppInfo.schemaVersion` thành `dbSchemaVersion` ở backend, để tên nói rõ đây là version của database schema. Cập nhật test backend.

## What this actually means

The GraphQL type `AppInfo` in `apps/backend/app/graphql/schema.py` renames its field `schemaVersion` to `dbSchemaVersion`, by renaming the Python attribute `schema_version` to `db_schema_version`. The type stays `String!` and the value still comes from `app_info.get_schema_version()`, which reads the `schema_version` row of `app_meta`. The resolver keeps its error mapping. The backend tests in `apps/backend/tests/test_app_info.py` query the new name.

## Acceptance criteria

- [ ] `POST /graphql` with `{ appInfo { dbSchemaVersion } }` returns HTTP 200 with no `errors`, and `data.appInfo.dbSchemaVersion` equals the `value` of the `schema_version` row in `app_meta`.
- [ ] `POST /graphql` with `{ appInfo { schemaVersion } }` returns `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, `{ appInfo { dbSchemaVersion } }` returns `data` as `null` and the code `DATABASE_UNAVAILABLE`, with no connection details in the response.
- [ ] Every other test in `apps/backend/tests/` still passes.

## Out of scope

- Keeping `schemaVersion` as a deprecated alias.
- Renaming the `schema_version` key in the `app_meta` table, or a migration.
- Renaming `get_schema_version` or `SCHEMA_VERSION_KEY` in `apps/backend/app/services/app_info.py`.

## Open questions

None.

## Questions asked

- Q1: Keep the old name as a deprecated alias? Answer: no, a plain rename. Accepted with `yes`.
- Q2: Does the database key change too? Answer: no, only the GraphQL field and its Python attribute. Accepted with `yes`.
- Q3: What is the file scope? Answer: `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_app_info.py`. Accepted with `yes`.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the app API is GraphQL served by Strawberry, and a renamed field on `AppInfo` is consistent with it.

On hold: old test task
