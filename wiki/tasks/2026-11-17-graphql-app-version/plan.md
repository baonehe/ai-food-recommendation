# Plan for graphql-app-version

> [!SUCCESS] Approved
> Created `2026-11-17` · Updated `2026-11-17` · Kind `feature` · Risk `high` · Requirement `2295553498 3213`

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
<!-- What the user agreed to in /baozi-plan step 5, before any plan text:
     the files, the behavior in scope, and the behavior out of scope. It
     changes only with the user's new yes. Empty for a plan approved at the
     trusted or continuous level. -->

- Files: `apps/backend/app/graphql/schema.py` and a new `apps/backend/tests/test_graphql_app_version.py`.
- In scope: a `Query.appVersion: String!` field after `serverWeekday` that returns `project.version` of `apps/backend/pyproject.toml` through the existing `read_project_version`, with no database read, and four tests for it.
- Out of scope: any frontend use of the field, a codegen rerun, a change to `AppInfo`, `appInfo`, or `schemaVersion`, a change to `read_project_version` or the OpenAPI version, a REST endpoint, and authentication.

## Options considered

The data is one `str`, the `project.version` value of `apps/backend/pyproject.toml`. It has no states and no input. The options differ only in when the file is read.

### Option A: `read once at import`

`schema.py` imports `PYPROJECT_PATH` and `read_project_version` from `app.version` and sets a module constant `APP_VERSION = read_project_version(PYPROJECT_PATH)` next to `WEEKDAY_NAMES`. The resolver returns that constant. This is the same call `main.py:12` makes for OpenAPI, at the same moment, process start. It costs one more read of a small file at startup. A missing or broken `pyproject.toml` stops the app at import, which `main.py:12` already does today.

### Option B: `read on every request`

The resolver calls `read_project_version(PYPROJECT_PATH)` each time `appVersion` is selected. Each such query opens and parses `pyproject.toml`. An edit to the file while the process runs would make `appVersion` differ from `info.version`, which `main.py` read at start, and that breaks the second acceptance criterion. A file error at request time would come back as `INTERNAL_ERROR` through `CodedErrors`.

### Recommendation

Option A. Both values come from one call on one path at process start, so `appVersion` always equals `info.version`, and a request does no file I/O.

## Breakdown

1. Create `apps/backend/tests/test_graphql_app_version.py` with the four tests below, mirroring `test_server_weekday.py`. `APP_VERSION_QUERY = "{ appVersion }"`, the `UNREACHABLE_URL` constant, and the `client` and `unreachable_database` fixtures are copied from it. The expected version is read with `tomllib` from `BACKEND_PYPROJECT = Path(__file__).resolve().parents[1] / "pyproject.toml"`, as `test_app_version.py` does.
   - `test_app_version_is_the_project_version_in_pyproject`: status 200, no `errors`, `data.appVersion` equals `project.version`.
   - `test_app_version_equals_the_openapi_info_version`: `data.appVersion` equals `client.get("/openapi.json").json()["info"]["version"]`.
   - `test_app_version_returns_when_the_database_refuses_connections`: with `unreachable_database`, no `errors` and `data.appVersion` equals `project.version`.
   - `test_app_version_with_a_sub_selection_reports_bad_request`: `{ appVersion { x } }` gives `data` `None`, codes `["BAD_REQUEST"]`, and `"must not have a selection"` in `errors[0].message`.
2. Run `docker compose exec backend uv run pytest tests/test_graphql_app_version.py`. All four fail. The first three fail on a missing `appVersion`, and the fourth fails on the message, which is `Cannot query field 'appVersion' on type 'Query'.` before the field exists.
3. In `apps/backend/app/graphql/schema.py`, import `PYPROJECT_PATH` and `read_project_version` from `app.version`, add `APP_VERSION: str = read_project_version(PYPROJECT_PATH)` after `WEEKDAY_NAMES`, and add `def app_version(self) -> str` with `@strawberry.field` after `server_weekday`, returning `APP_VERSION`. Strawberry names it `appVersion`.
4. Run the same file again. All four pass.
5. Run the backend suite, `docker compose exec backend uv run pytest`. All eight test files pass, including the seven existing ones.
6. Commit with `feat: add appVersion GraphQL field returning the backend project version`.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_graphql_app_version.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:72-74`: the shape of a scalar field with no database read. Put `app_version` right after it.
- `apps/backend/app/graphql/schema.py:10-18`: a module constant the resolver returns. Put `APP_VERSION` after it.
- `apps/backend/app/main.py:8-12`: the import of `PYPROJECT_PATH` and `read_project_version`, and the call that sets the OpenAPI version.
- `apps/backend/tests/test_server_weekday.py:1-34`: imports, the query constant, `UNREACHABLE_URL`, and the `client` and `unreachable_database` fixtures.
- `apps/backend/tests/test_server_weekday.py:37-43`: the data test, with status 200 and no `errors`.
- `apps/backend/tests/test_server_weekday.py:56-64`: the database-refused test.
- `apps/backend/tests/test_server_weekday.py:67-72`: the sub-selection test, extended with the message check.
- `apps/backend/tests/test_app_version.py:2`, `:14`, and `:35-40`: reading `project.version` with `tomllib` and reading `info.version` from `/openapi.json`.

## Blast radius

The change adds one field to `Query` and one read of `pyproject.toml` when `app.graphql.schema` is imported. The one fact it is safe because of: a GraphQL response holds only the fields a query selects, so every existing query returns the same data. Rung 4. A throwaway probe outside the repo ran with `apps/backend/.venv` and built a `Query` subclass with `app_version` under `CodedErrors`. `{ health serverWeekday }` returned the same data on the old and new schema. `{ appVersion }` returned `0.1.0` with no errors. The import-time value and `app.openapi()["info"]["version"]` were both `0.1.0`.

- `apps/backend/app/main.py:7` is the only importer of `app.graphql.schema`, found by `grep -rn "graphql.schema" apps/backend/app apps/backend/tests`. It already reads `pyproject.toml` at import on line 12, so the new read adds no failure the app does not have today. Rung 2.
- `apps/backend/tests/test_app_version.py:17-27` reloads `app.main` with a patched `PYPROJECT_PATH`. The reload does not re-run `app.graphql.schema`, which stays in `sys.modules`, so `APP_VERSION` keeps the real version during that test. No test in that file selects `appVersion`. Rung 3.
- `apps/frontend/codegen.ts:4` introspects the live schema, and `apps/frontend/src/gql/graphql.ts:25-28` is already stale, listing only `appInfo`. The only document, `apps/frontend/src/graphql/app-info.graphql:1-5`, selects `appInfo`, so a later codegen run adds a type and changes no query. `apps/frontend/src/app/page.test.tsx:82-90` compares that document only. Rung 2.
- No `schema.graphql`, snapshot file, or whole-schema test exists in either app, so nothing pins the full schema shape. Rung 2, by search.

## Answered up front

- Tests: `docker compose exec backend uv run pytest`, the backend half of the full suite in `knowledge-base/operations/commands.md:16`. The change touches no frontend file.
- Questions the build may raise: three, each answered below.
  - The sub-selection test also checks the message `must not have a selection` (decided without asking). The probe showed `{ appVersion { x } }` returns `BAD_REQUEST` before the field exists too, with `Cannot query field`, so code alone would pass without the field. The message is graphql-core's wording at the version `apps/backend/uv.lock` pins.
  - The resolver reads the version through `app.version` directly, with no service, as `health` and the `server_*` fields do (decided without asking). It holds no business logic, so the resolver boundary in `ARCHITECTURE.md` holds.
  - The second acceptance criterion holds for the app one process builds, and not for an app that `test_app_version.py:17-27` rebuilds by reloading `app.main` with a patched path (decided without asking). Reading `info.context["request"].app.version` would cover that case but would skip `read_project_version`, which the requirement names as the source.
<!-- Use `Waived` with the user's reason when there is no full-suite command.
     Add optional fields only when the task needs them, and fill each field you add.
     `Unused code` is `delete` or `keep`.
     `Base` is the ref `base-ref.sh` prints.
     `Questions the build may raise` has each question with its answer, or `None:` with a reason. -->

## Test seams
<!-- One line per seam: the seam, what it catches, and what it misses.
     /baozi-plan step 8 says which seam to prefer. -->

- `POST /graphql` through `TestClient(app)`, the highest seam the backend has. It catches a wrong field name, a wrong value, a database read, and a lost `CodedErrors` code. It misses a production process started from a different working directory, which `PYPROJECT_PATH` covers by resolving from `version.py` itself.
- `GET /openapi.json` on the same `app`. It catches `appVersion` and `info.version` drifting apart. It misses nothing more in this scope.

## Replaced tests
<!-- Refactor only. One line per deleted test, as
     - Waived: path/old.test.ts::case -> path/interface.test.ts::case
     test-gate.sh refuses a run below Baseline unless every deletion is
     here, and checks each replacement test file exists. The In /baozi-plan
     section of .claude/playbooks/refactor.md says when to list one. Empty
     otherwise. -->

## Measurement
<!-- Only when Kind is perf: the command that measures the slowness, what
     number it prints, and the number it must reach. /baozi-test runs it on the
     base commit and on the branch. plan-gate.sh refuses a perf plan while
     this is empty. Leave it empty otherwise. -->

## Screens
<!-- Only when Kind is visual-parity: one line per screen that must look the
     same after the change, with its viewport size, such as
     `- /checkout at 1280x800`. /baozi-test captures each on the base commit and
     on the branch. plan-gate.sh refuses a visual-parity plan while this is
     empty. Leave it empty otherwise. -->

## Features to verify
<!-- One line per feature, as `- `<name>``, the file name of its
     knowledge-base/features/ entry without .md. test-gate.sh refuses a
     listed feature that lacks a passing success row or a passing failure
     row. /baozi-plan step 8 says which features to list. Empty otherwise. -->

## Risks
<!-- What could break that is not in the file list above. -->

- Risk `high`: `risk-areas.sh --plan` selects the `api` and `security` review domains for `apps/backend/app/graphql/schema.py`, and both are in `risky-domains.txt`. The change itself is one added field with no input, no auth, and no database read.
- The field publishes the backend version to any caller without authentication, which the requirement accepts. `/openapi.json` already publishes the same value.
- `apps/frontend/src/gql/graphql.ts` stays without `appVersion` until someone reruns codegen, which the requirement leaves out of scope.

## Rollback

Revert the commit. It removes the field and the test file, and no data, migration, or config changes with it.
