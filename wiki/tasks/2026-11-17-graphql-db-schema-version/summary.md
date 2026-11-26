# Summary of graphql-db-schema-version

> [!NOTE] Draft
> Created `2026-11-18` · Updated `2026-11-18` · Kind `feature` · Risk `high`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

The GraphQL type `AppInfo` publishes the `schema_version` row of `app_meta` as `dbSchemaVersion` and no longer has `schemaVersion`. Strawberry derives the GraphQL name from the Python attribute, so the change renames the attribute and its one constructor call. A query that selects `schemaVersion` now gets `BAD_REQUEST` from `CodedErrors`. `get_schema_version`, `SCHEMA_VERSION_KEY`, and the row keep their names, so no migration runs.

```diff
 class AppInfo:
-    schema_version: str
+    db_schema_version: str

-            return AppInfo(schema_version=app_info.get_schema_version())
+            return AppInfo(db_schema_version=app_info.get_schema_version())
```

Read `apps/backend/app/graphql/schema.py` and the new test `test_app_info_reports_bad_request_for_the_old_schema_version_field` in `apps/backend/tests/test_app_info.py` closely. The diff from `origin/HEAD` also lists `apps/backend/tests/test_graphql_app_version.py`, which earlier commits on this branch changed. This task did not touch it.

## Why

The project owner wants the field name to say that the value is the database schema version, and not the app version that `appVersion` returns. Left as `schemaVersion`, the two names read as the same kind of value.

## Acceptance criteria

- [x] `POST /graphql` with the query `{ appInfo { dbSchemaVersion } }` returns HTTP 200 with no `errors`, and `data.appInfo.dbSchemaVersion` equals the `value` of the `schema_version` row in `app_meta`. · Evidence: `test_app_info_returns_the_schema_version_stored_in_app_meta` passed in the 35-test backend run
- [x] `POST /graphql` with the query `{ appInfo { schemaVersion } }` returns `data` as `null` and `errors[].extensions.code` equal to `BAD_REQUEST`. · Evidence: `test_app_info_reports_bad_request_for_the_old_schema_version_field` passed in the 35-test backend run
- [x] With `DATABASE_URL` pointing at a database that refuses connections, the query `{ appInfo { dbSchemaVersion } }` returns `data` as `null`, `errors[].extensions.code` equal to `DATABASE_UNAVAILABLE`, and no password or host from the URL. · Evidence: `test_app_info_reports_database_unavailable_without_exception_text` passed in the 35-test backend run
- [x] Every test in `apps/backend/tests/test_app_info.py` queries `dbSchemaVersion` where it queried `schemaVersion`, and the whole backend suite passes. · Evidence: `docker compose exec backend uv run pytest` printed `35 passed`. Only the `BAD_REQUEST` test still sends `schemaVersion`, on purpose
- [x] `git diff --name-only` against the base branch lists only paths under `apps/backend/`, apart from this task's folder. · Evidence: `git diff --name-only e1e9455e4b80f9c5813c1533d220c8e87b4884d1` listed `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_app_info.py`, this task's folder, and `knowledge-base/tasks/README.md`, which the `task-dashboard` hook rewrites

## Tests

`docker compose exec backend uv run pytest && docker compose exec frontend npm test` ran in this session. The backend run printed `35 passed` and the frontend run printed `14 passed`. `docker compose exec backend uv run ruff check`, `ruff format --check`, and `mypy app` each exited 0 in this session.

Not tested. The frontend page against the real backend, because the requirement accepts that it breaks until a later task, and `page.test.tsx` mocks `fetch`. The build, because no build command ran.

## Evidence

None recorded.

## Merge danger

The change removes `AppInfo.schemaVersion` and adds `AppInfo.dbSchemaVersion` with the same value. Every query that selects `schemaVersion` stops working. Rung 4. A throwaway probe outside the repo ran with `apps/backend/.venv` and Strawberry 0.339.1, the version `apps/backend/uv.lock:619-620` pins, on an `AppInfo` with only `db_schema_version`. `{ appInfo { dbSchemaVersion } }` returned `{"appInfo": {"dbSchemaVersion": "1"}}` with no errors. `{ appInfo { schemaVersion } }` and `query AppInfo { appInfo { schemaVersion } }` returned `data` `None` and the error `Cannot query field 'schemaVersion' on type 'AppInfo'. Did you mean 'dbSchemaVersion'?` with no `original_error`, which `CodedErrors` at `schema.py:32-33` turns into `BAD_REQUEST`.

- `apps/frontend/src/app/page.tsx:8` sends `query AppInfo { appInfo { schemaVersion } }`, the query the probe ran. The page gets code `BAD_REQUEST`, which `ERROR_MESSAGES` at `page.tsx:15-20` does not list, so it shows `Something went wrong. Try again in a moment.` The requirement accepts this until a later task. Rung 4 through the probe, then rung 2 by reading `page.tsx:24-35` and `:49-53`.
- `knowledge-base/operations/setup.md:29-30` sends `{ appInfo { schemaVersion } }` and expects `{"data":{"appInfo":{"schemaVersion":"1"}}}`. It gets the `BAD_REQUEST` error instead. The requirement leaves the page out of scope. Rung 4 through the probe.
- `apps/frontend/src/graphql/app-info.graphql:3` selects `schemaVersion`, so the next codegen run against the new backend fails validation, and `apps/frontend/src/gql/graphql.ts:22` and `:32` stay as they are until a frontend task. Rung 2, by reading the files.
- `apps/frontend/src/app/page.test.tsx` mocks `fetch` with `schemaVersion` bodies and never reaches the backend, so it keeps passing and does not catch the break. Rung 2, by search.
- `apps/backend/app/main.py:7` is the only importer of `app.graphql.schema`, and nothing outside `schema.py` builds `AppInfo`, found by `grep -rn "AppInfo\|get_schema_version" apps/backend/app apps/backend/tests`. Rung 2.
- No `schema.graphql`, snapshot file, or whole-schema test exists in either app, so nothing pins the full schema shape. Rung 2, by search.

## Handover checklist

- [x] Acceptance criteria · Evidence: all five criteria above are ticked with a named test or command
- [ ] Lint, type check, tests, build · Not verified: lint, type check, and tests passed in this session, but no build command ran and no CI result is recorded
- [x] Architecture, design system, API contract · Evidence: `review.md` is `Cleared` and holds no open 🔴 finding
- [x] Tests for new behavior · Evidence: `test_app_info_reports_bad_request_for_the_old_schema_version_field` covers the one new behavior, the old field answering `BAD_REQUEST`
- [x] Secrets · Evidence: `git diff --name-only e1e9455e4b80f9c5813c1533d220c8e87b4884d1` lists no `.env` file and no key
- [ ] Documentation · Not verified: `knowledge-base/operations/setup.md:29-30` still queries `schemaVersion`, and its patch is deferred below

## Decisions made without asking

None.

## Knowledge base updates

Deferred to `/baozi-knowledge`.

- `knowledge-base/operations/setup.md:29-30`, in the section **The one command that proves setup worked**. After the merge, the check query fails with `BAD_REQUEST`. Proposed patch:

      command: curl -s -X POST http://localhost:8000/graphql -H 'content-type: application/json' -d '{"query":"{ appInfo { dbSchemaVersion } }"}'
      expected output: {"data":{"appInfo":{"dbSchemaVersion":"1"}}}

`kb-pointer-check.sh` printed no broken pointer.

## Rollback

One-way. The change removes a public GraphQL field, which is a changed public contract. Revert this task's code commit, the one that changes `schema.py` and `test_app_info.py`. It restores `AppInfo.schemaVersion` and the old tests, and no data, migration, or config changes with it.

## Deployment

None.

## Open items

- Danger: from the merge until a frontend task lands, `http://localhost:3000` shows `Something went wrong. Try again in a moment.`, and the curl check in `knowledge-base/operations/setup.md` fails. The requirement accepts both.
- Danger: `apps/frontend/src/graphql/app-info.graphql:3` selects `schemaVersion`, so the next codegen run against the new backend fails validation.
- Danger: the frontend tests mock `fetch`, so they keep passing through the break. Only a live check of the page shows it.
- Test Result: the build was not run, and no CI result is recorded.
- Test Result: `knowledge-base/operations/setup.md` is not updated. The patch is deferred to `/baozi-knowledge`.
- Test Result: 🟡 `steps.yml:19` says `implement.status` is `In progress` while `progress.md` says `Complete`. `task-step.sh --set . 2026-11-17-graphql-db-schema-version implement Complete` is the only writer that keeps both in step.
- Test Result: 🟢 `apps/backend/tests/test_app_info.py:43` repeats `test_an_invalid_query_reports_bad_request` with only the query changed. One `pytest.mark.parametrize` would keep the check in one place.
- Test Result: 🟢 `progress.md:52` records that the simplify pass read `20812b8..HEAD`, while `scope-check.sh` and the review measure from `e1e9455`, so its notes mix in items from the graphql-app-version task.
- Test Result: 🟢 `progress.md:26` leaves **Decisions made without asking** empty, and the choice of the simplify range sits under **Noticed**.
- Test Result: 🟢 `progress.md:48` says "about 11 places" for a count that a search measures exactly.
