# Plan for graphql-db-schema-version

> [!SUCCESS] Approved
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk `high` · Requirement `1513437237 4279`

<!-- Status: Draft until the user approves it · Approved once they do ·
     Superseded when /baozi-plan renames this file to plan.vN.md and writes a new one.
     Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity.
     Requirement: what `plan-gate.sh --requirement-sum` printed for the
     requirement this plan answers. Once requirement.md changes, plan-gate.sh
     refuses the plan until /baozi-plan plans it again.
     Approved by: absent unless /baozi-task or /baozi-plan approved the plan without
     asking. It is `trusted` for a trivial or small plan at the trusted level,
     `continuous` for a plan of a task a map approved for a continuous
     run links, and `flow` for a repair plan the planner approved after a
     review round. plan-gate.sh refuses `trusted` unless autonomy-level.sh and
     task-size.sh agree, `continuous` unless autonomy-level.sh and
     continuous-approval.sh agree, and `flow` unless .claude/flow.yml sets
     planner-decides: yes and the user approved plan.v1.md. -->

## Agreed scope

- Files: `apps/backend/app/graphql/schema.py` and `apps/backend/tests/test_app_info.py`.
- In scope: `AppInfo.schemaVersion` renamed to `AppInfo.dbSchemaVersion: String!`, returning the `schema_version` row of `app_meta`, the existing tests switched to `dbSchemaVersion`, and one new test that `schemaVersion` answers `BAD_REQUEST`.
- Out of scope: keeping `schemaVersion` as a deprecated field, any frontend file, a codegen rerun, `knowledge-base/operations/setup.md`, renaming `get_schema_version`, `SCHEMA_VERSION_KEY`, or the `schema_version` row, any migration, and any other field of `Query`.

## Options considered

The data is one `str`, the `value` of the `schema_version` row, which `app_info.get_schema_version()` reads once per `appInfo` selection. `AppInfo` publishes it under one name, `dbSchemaVersion`.

### Option A: `rename the stored field`

`AppInfo` stores `db_schema_version: str` in place of `schema_version: str`, and the `app_info` resolver builds `AppInfo(db_schema_version=app_info.get_schema_version())`. Strawberry names the field `dbSchemaVersion`. The change is two lines in `schema.py`, and the Python name follows the GraphQL name, as every other field in the file does.

### Option B: `keep the Python name and set the GraphQL name`

`AppInfo` keeps `schema_version: str = strawberry.field(name="dbSchemaVersion")`, and the resolver stays as it is. It changes one line, but the Python attribute and the GraphQL field then carry different names, which no other field in `schema.py` does, and a reader searching for `db_schema_version` finds nothing.

### Recommendation

Option A. The Python name and the GraphQL name stay the same word, as they are for every other field in `schema.py`.

## Breakdown

1. In `apps/backend/tests/test_app_info.py`, set `APP_INFO_QUERY = "{ appInfo { dbSchemaVersion } }"`, and change the expected body in `test_app_info_returns_the_schema_version_stored_in_app_meta` to `{"data": {"appInfo": {"dbSchemaVersion": expected}}}`. Add one test after it:
   - `test_app_info_reports_bad_request_for_the_old_schema_version_field`: `{ appInfo { schemaVersion } }` returns `data` `None` and codes `["BAD_REQUEST"]`.
2. Run `docker compose exec backend uv run pytest tests/test_app_info.py`. Every test that sends `APP_INFO_QUERY` fails, because `dbSchemaVersion` does not exist yet and the response holds a `BAD_REQUEST` error. The new test fails, because `schemaVersion` still returns data. `test_an_invalid_query_reports_bad_request` and the two CORS tests pass.
3. In `apps/backend/app/graphql/schema.py`, change `AppInfo` to store `db_schema_version: str`, and change the resolver to `AppInfo(db_schema_version=app_info.get_schema_version())`.
4. Run the same file again. Every test passes.
5. Run the backend suite, `docker compose exec backend uv run pytest`, then `docker compose exec backend uv run ruff check`, `docker compose exec backend uv run ruff format --check`, and `docker compose exec backend uv run mypy app`. Each exits 0.
6. Run `git diff --name-only 25b296b`, the commit this task starts from. It lists only `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_app_info.py`, files in this task's folder, and `knowledge-base/tasks/README.md`.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_app_info.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:46-48`: the `AppInfo` type to change.
- `apps/backend/app/graphql/schema.py:53-60`: the `app_info` resolver and its `OperationalError` mapping, which stays as it is apart from the constructor argument.
- `apps/backend/tests/test_app_info.py:13`: the query constant to change.
- `apps/backend/tests/test_app_info.py:31-40`: the data test whose expected body changes.
- `apps/backend/tests/test_app_info.py:88-92`: `test_an_invalid_query_reports_bad_request`, the shape of the new `BAD_REQUEST` test.

## Blast radius

The change removes `AppInfo.schemaVersion` and adds `AppInfo.dbSchemaVersion` with the same value. Every query that selects `schemaVersion` stops working. Rung 4. A throwaway probe outside the repo ran with `apps/backend/.venv` and Strawberry 0.339.1, the version `apps/backend/uv.lock:619-620` pins, on an `AppInfo` with only `db_schema_version`. `{ appInfo { dbSchemaVersion } }` returned `{"appInfo": {"dbSchemaVersion": "1"}}` with no errors. `{ appInfo { schemaVersion } }` and `query AppInfo { appInfo { schemaVersion } }` returned `data` `None` and the error `Cannot query field 'schemaVersion' on type 'AppInfo'. Did you mean 'dbSchemaVersion'?` with no `original_error`, which `CodedErrors` at `schema.py:32-33` turns into `BAD_REQUEST`.

- `apps/frontend/src/app/page.tsx:8` sends `query AppInfo { appInfo { schemaVersion } }`, the query the probe ran. The page gets code `BAD_REQUEST`, which `ERROR_MESSAGES` at `page.tsx:15-20` does not list, so it shows `Something went wrong. Try again in a moment.` The requirement accepts this until a later task. Rung 4 through the probe, then rung 2 by reading `page.tsx:24-35` and `:49-53`.
- `knowledge-base/operations/setup.md:29-30` sends `{ appInfo { schemaVersion } }` and expects `{"data":{"appInfo":{"schemaVersion":"1"}}}`. It gets the `BAD_REQUEST` error instead. The requirement leaves the page out of scope. Rung 4 through the probe.
- `apps/frontend/src/graphql/app-info.graphql:3` selects `schemaVersion`, so the next codegen run against the new backend fails validation, and `apps/frontend/src/gql/graphql.ts:22` and `:32` stay as they are until a frontend task. Rung 2, by reading the files.
- `apps/frontend/src/app/page.test.tsx` mocks `fetch` with `schemaVersion` bodies and never reaches the backend, so it keeps passing and does not catch the break. Rung 2, by search.
- `apps/backend/app/main.py:7` is the only importer of `app.graphql.schema`, and nothing outside `schema.py` builds `AppInfo`, found by `grep -rn "AppInfo\|get_schema_version" apps/backend/app apps/backend/tests`. Rung 2.
- No `schema.graphql`, snapshot file, or whole-schema test exists in either app, so nothing pins the full schema shape. Rung 2, by search.

## Answered up front

- Tests: `docker compose exec backend uv run pytest`, the backend half of the full suite in `knowledge-base/operations/commands.md:16`. The change touches no frontend file.
- Base: `origin/HEAD`, which `base-ref.sh` prints. It is the fork point the scripts diff against, and criterion 5 compares against `25b296b`, as the answer below says.
- Questions the build may raise: two, each answered below.
  - The test names that mention `schema_version` keep their names, because they describe the `app_meta` row, which keeps its name (decided without asking).
  - The `BAD_REQUEST` test checks the code and `data` only, not graphql-core's message text, because the code is the contract `knowledge-base/CONVENTIONS.md:47` sets (decided without asking).
- Acceptance criterion 5 compares against `25b296b`, the HEAD of `test/c5-live-checks` when this task starts, not against `origin/HEAD`. The eight commits from `fb3ea6a` to `25b296b` are not on `origin/HEAD` yet, and `git diff --name-only origin/HEAD` already lists 167 paths outside `apps/backend/`, from the Baozi upgrade and the graphql-app-version task. `scope-check.sh` and `review-delta.sh` measure from the `Started at` commit in `progress.md` too. The task stays on `test/c5-live-checks`, and `/baozi-handover` decides whether it ships in its own MR (decided without asking).
- `knowledge-base/tasks/README.md` is the task dashboard that the `task-dashboard` hook rewrites after every write under `knowledge-base/tasks/`, so criterion 5 counts it with this task's folder (decided without asking).

## Test seams

- `POST /graphql` through `TestClient(app)`, the highest seam the backend has. It catches a wrong field name, the old name still answering, and a lost `DATABASE_UNAVAILABLE`, `INTERNAL_ERROR`, or `BAD_REQUEST` code. It misses the frontend page against the real backend, which the requirement accepts as broken until a later task.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

- Risk `high`: `apps/backend/app/graphql/schema.py` matches the `api` and `security` rows of the Review triggers table in `knowledge-base/CONVENTIONS.md:114-115`, and both are risky domains. The change removes a public field that two callers in this repository use, with no new input, no auth change, and no new database read.
- From the merge until a frontend task lands, `http://localhost:3000` shows the fallback error and the curl check in `knowledge-base/operations/setup.md` fails. The requirement accepts both.
- The frontend tests keep passing through the break, because they mock `fetch`, so only a live check of the page shows it.

## Rollback

Revert this task's code commit, the one that changes `schema.py` and `test_app_info.py`. It restores `AppInfo.schemaVersion` and the old tests, and no data, migration, or config changes with it.
