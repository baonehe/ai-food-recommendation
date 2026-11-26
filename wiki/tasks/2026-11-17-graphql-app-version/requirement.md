# graphql-app-version

> [!SUCCESS] Agreed
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk ``

## What the client asked for

add an appVersion GraphQL field to the backend that returns the backend's project version, with a test

## What this actually means

The GraphQL `Query` type in `apps/backend/app/graphql/schema.py` gets a field `appVersion` of type `String!`, placed after `serverWeekday`. It returns the `project.version` string of `apps/backend/pyproject.toml`, read through the existing `read_project_version` in `apps/backend/app/version.py`, so it equals `info.version` in `/openapi.json`. The resolver reads nothing from the database, so it answers while Postgres is down. The frontend does not use it in this task. The tests live in a new file `apps/backend/tests/test_graphql_app_version.py`.

## Acceptance criteria

- [ ] `POST /graphql` with the query `{ appVersion }` returns HTTP 200 with no `errors`, and `data.appVersion` equals `project.version` in `apps/backend/pyproject.toml`.
- [ ] `data.appVersion` equals `info.version` in the response of `GET /openapi.json` from the same app.
- [ ] With `DATABASE_URL` pointing at a database that refuses connections, the same query still returns `data.appVersion` and no `errors`.
- [ ] The query `{ appVersion { x } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`.
- [ ] The seven existing test files in `apps/backend/tests/` (`test_app_info.py`, `test_app_title.py`, `test_app_version.py`, `test_health.py`, `test_server_date.py`, `test_server_time.py`, `test_server_weekday.py`) still pass.

## Out of scope

- Any use of `appVersion` in the frontend, and a rerun of GraphQL Code Generator, so `apps/frontend/src/gql/graphql.ts` does not list the field yet.
- A change to `AppInfo`, `appInfo`, or `schemaVersion`.
- A change to `read_project_version` or to the OpenAPI version.
- A REST endpoint for the version.
- Authentication on the field.

## Open questions

None.

## Questions asked

- Q1: Name, type, and place of the field? Answer: field `appVersion` of type `String!` directly on `Query`, after `serverWeekday`, with no database read and no change to `AppInfo`. Accepted with `yes`.
- Q2: Where does the value come from? Answer: the `project.version` string of `apps/backend/pyproject.toml`, through the existing `read_project_version`, so it equals `info.version` in `/openapi.json`. Accepted with `yes`.
- Q3: What does done look like? Answer: four tests in a new file `apps/backend/tests/test_graphql_app_version.py`, one for each of the first four acceptance criteria. Accepted with `yes`.
- Q4: What is not included? Answer: the five items under Out of scope. Accepted with `yes`.
- Q5: Who asked, for what, and is there a deadline or constraint? Answer: the project owner, to read the backend version over GraphQL without `/openapi.json`. No deadline and no other constraint. Accepted with `yes`.

## Recorded rules checked

None: `knowledge-base/domain/` does not exist, so no domain page applies. `knowledge-base/decisions/2026-11-03-use-graphql.md` says the whole app API is GraphQL served by Strawberry, and a field on `Query` is consistent with it. `DECLINED.md` does not exist.
