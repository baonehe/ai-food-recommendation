# Plan for rename-db-schema-version

> [!SUCCESS] Approved
> Created `2026-11-18` · Updated `2026-11-18` · Kind `feature` · Risk `low` · Requirement `1518408159 2326`

## Agreed scope

- Files: `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_app_info.py`.
- In scope: rename the `AppInfo` attribute `schema_version` to `db_schema_version`, so the GraphQL field is `dbSchemaVersion`, and make the backend tests query the new name.
- Out of scope: a deprecated alias, the `app_meta` key, and the names in `app/services/app_info.py`.

## Options considered

### Option A: plain rename

Rename the attribute and its one constructor call in `Query.app_info`. Strawberry turns `db_schema_version` into `dbSchemaVersion`. Two files change.

### Option B: rename with a deprecated alias

Add a second field `schema_version` with `deprecation_reason`. It keeps old queries working, which the requirement does not ask for, and adds a field to remove later.

### Recommendation

Option A, because Q1 chose a plain rename.

## Breakdown

1. Change `APP_INFO_QUERY` in `apps/backend/tests/test_app_info.py` to `{ appInfo { dbSchemaVersion } }` and the expected key to `dbSchemaVersion`. Add a test that `{ appInfo { schemaVersion } }` reports `BAD_REQUEST`. Run the file on the base and record the failures.
2. Rename `schema_version` to `db_schema_version` in `AppInfo` and in `Query.app_info` in `apps/backend/app/graphql/schema.py`. Watch the file pass.
3. Run the full backend suite, then `ruff check`, `ruff format --check`, and `mypy app`.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_app_info.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:44-55`: the `AppInfo` type and the `app_info` resolver that builds it.
- `apps/backend/tests/test_app_info.py:93-97`: the `BAD_REQUEST` assertion for an unknown field.

## Blast radius

Dependents found by searching `apps/backend` for `schema_version`, `schemaVersion`, and `AppInfo(`:

- `apps/backend/app/services/app_info.py` reads the `schema_version` row. It keeps its names, so it is unaffected.
- `apps/backend/app/main.py:7` mounts `schema` and reads no field.
- `apps/backend/tests/test_app_info.py` queries the field and is in the file list.

## Answered up front

- Tests: `docker compose exec backend uv run pytest`
- Unused code: delete
- Base: `origin/HEAD`
- Questions the build may raise: None: the rename has one name and one place.

## Test seams

- `POST /graphql` through `TestClient(app)`. It catches a wrong field name and a lost error mapping. It misses the deployed service.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

- Risk `low`: two files and a local revert.

## Rollback

Revert the commit.
