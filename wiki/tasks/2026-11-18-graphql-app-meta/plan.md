# Plan for graphql-app-meta

> [!SUCCESS] Approved
> Created `2026-11-18` · Updated `2026-11-18` · Kind `feature` · Risk `high` · Requirement `601993685 6481`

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

- Files: `apps/backend/app/graphql/schema.py` and a new `apps/backend/tests/test_app_meta.py`. The read uses the existing `app.repositories.app_meta.get_value`.
- In scope: `Query.appMeta(key: String!): String`, the key check before any database read with `BAD_REQUEST`, `null` for a missing row, `DATABASE_UNAVAILABLE` for an unreachable database, and the tests the acceptance criteria name.
- Out of scope: any frontend file, a codegen rerun, writing `app_meta` rows, a migration, an allowlist, authentication, rate limiting, `appInfo` and every other field of `Query`, and `knowledge-base/` pages outside this task's folder.

## Options considered

The input is one `str`, the `key` argument. It is either a valid key, which the whole pattern `[a-z0-9_]{1,64}` matches, or an invalid one. A valid key leads to one of three outcomes: the row's `value` as `str`, `None` for no row, or `DATABASE_UNAVAILABLE` when `get_value` raises `OperationalError`. An invalid key leads to one outcome, `BAD_REQUEST`, with no call to `get_value`.

### Option A: `check the key in the resolver`

`schema.py` gets a module constant `APP_META_KEY_PATTERN = re.compile(r"[a-z0-9_]{1,64}")`. The new resolver `app_meta(self, key: str) -> str | None` raises `GraphQLError("Invalid key", extensions={"code": "BAD_REQUEST"})` when `APP_META_KEY_PATTERN.fullmatch(key)` is `None`. Otherwise it returns `app_meta.get_value(key)` and maps `OperationalError` to `DATABASE_UNAVAILABLE` as `app_info` does. `fullmatch` refuses a trailing newline, and the explicit class `[a-z0-9_]` refuses the Arabic-Indic digit that `\d` or `\w` would accept. The argument stays `String!`, as the requirement names it, and the error keeps `data.appMeta` `null`.

### Option B: `a custom scalar for the key`

A `strawberry.scalar` named `AppMetaKey` checks the pattern in `parse_value` and `parse_literal`, and the argument becomes `key: AppMetaKey!`. graphql-core then rejects a bad key during argument coercion. The schema no longer reads `appMeta(key: String!)`, which the requirement fixes. A coercion error ends the whole operation, so `data` is `None` where criterion 4 expects `data.appMeta` `null`. graphql-core's coercion message repeats the value it refused, such as `Expected value of type 'AppMetaKey!', found "Schema_version"`, and criterion 5 forbids that.

### Recommendation

Option A. It keeps the argument type `String!` and controls the error message, and Option B breaks criteria 4 and 5.

## Breakdown

1. Create `apps/backend/tests/test_app_meta.py`. Copy the imports, the `client` fixture, `UNREACHABLE_URL`, and the `unreachable_database` fixture from `tests/test_app_info.py:1-28`, keeping only the imports used. Define `APP_META_QUERY = "query AppMeta($key: String!) { appMeta(key: $key) }"` and `INVALID_KEYS = ["", "a" * 65, "Schema_version", "schema-version", "schema version", "schema_version\n", "١"]`. Write these tests:
   - `test_app_meta_returns_the_value_of_the_schema_version_row`: read `expected` with `select value from app_meta where key = 'schema_version'`, as `test_app_info.py:32-35` does. Post `{ appMeta(key: "schema_version") }`. Assert status 200 and `response.json() == {"data": {"appMeta": expected}}`.
   - `test_app_meta_returns_null_for_a_missing_key`: post `{ appMeta(key: "no_such_key") }`. Assert `response.json() == {"data": {"appMeta": None}}`.
   - `test_app_meta_accepts_a_64_character_key`: key `"a_0" * 21 + "z"`, sent through `APP_META_QUERY` with `variables`. Assert `len(key) == 64` and `response.json() == {"data": {"appMeta": None}}`.
   - `test_app_meta_rejects_an_invalid_key`, parametrized over `INVALID_KEYS` and sent with `variables`. Assert `body["data"] == {"appMeta": None}`, the codes equal `["BAD_REQUEST"]`, and every error message equals `"Invalid key"`. When the key is not empty, walk every string value in the decoded `response.json()`, keys and values at every depth, and assert none contains the key. `response.text` would not do, because JSON escapes the newline in `"schema_version\n"` and the raw key could never appear in it.
   - `test_app_meta_rejects_an_invalid_key_before_reading_the_database`, parametrized over `INVALID_KEYS` with `unreachable_database`. Assert the codes equal `["BAD_REQUEST"]`.
   - `test_app_meta_reports_database_unavailable_without_exception_text`, with `unreachable_database`. Post `{ appMeta(key: "schema_version") }`. Assert the codes equal `["DATABASE_UNAVAILABLE"]`, and that `"hunter2"` and `"127.0.0.1"` are not in `response.text`.
   - `test_app_meta_reports_database_unavailable_when_a_lock_blocks_the_query`: hold `lock table app_meta in access exclusive mode` as `test_app_info.py:122-133` does, post `{ appMeta(key: "schema_version") }`, and assert the codes equal `["DATABASE_UNAVAILABLE"]`.
2. Run `docker compose exec backend uv run pytest tests/test_app_meta.py`. Every test fails, because `appMeta` does not exist yet and every response has `data` `None`. The invalid-key tests fail on `data` or on the message, not on the code, since an unknown field also answers `BAD_REQUEST`.
3. In `apps/backend/app/graphql/schema.py`, add `import re` and `from app.repositories import app_meta`, then `APP_META_KEY_PATTERN` after `APP_VERSION`. Add `app_meta(self, key: str) -> str | None` as the last field of `Query`, as Option A describes. The pattern check comes before the `try` around `app_meta.get_value(key)`.
4. Run the same file again. Every test passes.
5. Run `docker compose exec backend uv run pytest`, then `docker compose exec backend uv run ruff check`, `docker compose exec backend uv run ruff format --check`, and `docker compose exec backend uv run mypy app`. Each exits 0.
6. Run `git diff --name-only 843fde4`, the commit this task starts from. It lists only `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_app_meta.py`, files in this task's folder, and `knowledge-base/tasks/README.md`.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_app_meta.py
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:8`: `from app.services import app_info`, the import style for `from app.repositories import app_meta`. The resolver method and the module share a name, as `app_info` does at line 54, and the method body reaches the module.
- `apps/backend/app/graphql/schema.py:11-20`: where module constants sit, for `APP_META_KEY_PATTERN`.
- `apps/backend/app/graphql/schema.py:53-60`: the `app_info` resolver and its `OperationalError` mapping to `DATABASE_UNAVAILABLE`, copied for `app_meta`.
- `apps/backend/app/repositories/app_meta.py:14-18`: `get_value(key: str) -> str | None`, which returns `None` for a missing row and opens its own `Session`.
- `apps/backend/tests/test_app_info.py:1-28`: imports, the `client` fixture, and the `unreachable_database` fixture. Each test file has its own copy, and no `conftest.py` exists.
- `apps/backend/tests/test_app_info.py:31-40`: reading the expected value from real Postgres.
- `apps/backend/tests/test_app_info.py:53-63`: the unreachable-database test, with the `hunter2` and `127.0.0.1` checks.
- `apps/backend/tests/test_app_info.py:122-133`: the lock-timeout test.

## Blast radius

The change adds one field to `Query` and changes nothing that exists. The one fact the change is safe because of: a `GraphQLError` the resolver raises with a `code` keeps that code through `CodedErrors`, and an invalid key returns before `get_value` runs. Rung 4. A throwaway probe outside the repo ran with `apps/backend/.venv` and Strawberry 0.339.1, the version `apps/backend/uv.lock:619-620` pins. It used the real `CodedErrors` from `schema.py` and a `Query` with the planned resolver, its database call replaced by a list append. The schema printed `appMeta(key: String!): String`. `Schema_version` and `""` returned `data` `{"appMeta": None}` and `[("Invalid key", {"code": "BAD_REQUEST"})]`, and the list held only `schema_version`. `{ appMeta }` returned `BAD_REQUEST` for the missing argument.

- `apps/backend/app/main.py:7` is the only importer of `app.graphql.schema`. It mounts the schema and does not read its fields. Rung 2, by search.
- `apps/backend/app/services/app_info.py:7` is the only caller of `get_value`, and `get_value` does not change. Rung 2, by search.
- `apps/frontend/codegen.ts:4` reads the schema from the live endpoint. An added field changes no selected type, so `apps/frontend/src/gql/graphql.ts` keeps its content until a codegen run. That run already fails today on `schemaVersion` in `apps/frontend/src/graphql/app-info.graphql:3`, which `2026-11-17-graphql-db-schema-version` left stale on purpose. Rung 2, by reading the files.
- No `schema.graphql`, snapshot, or whole-schema test exists in either app, so nothing pins the full schema shape. Rung 2, by search.

## Answered up front

- Tests: `docker compose exec backend uv run pytest`, the backend half of the full suite in `knowledge-base/operations/commands.md:16`. The change touches no frontend file.
- Base: `origin/HEAD`, which `base-ref.sh` prints. Criterion 9 compares against `843fde4`, the HEAD of `test/c5-live-checks` when this task starts, because `origin/HEAD..HEAD` holds 14 commits from earlier tasks (decided without asking).
- Questions the build may raise: five, each answered below.
  - The error message for an invalid key is the fixed text `Invalid key`. None of the invalid keys in criterion 4 is a substring of it (decided without asking).
  - The invalid-key tests send the key in `variables`, so a newline or a non-ASCII digit reaches the resolver without GraphQL string escaping. The hit, miss, and database tests use the inline literal the criteria write (decided without asking).
  - The check that no string in the decoded body contains the key is skipped for `""`, because the empty string is in every text. The fixed message assertion covers it (decided without asking).
  - The resolver calls the repository directly, as **Agreed scope** says, with no new service module. `knowledge-base/ARCHITECTURE.md` draws resolvers calling services, but no boundary row forbids this, and the read holds no business logic. `appInfo` keeps its service.
  - `knowledge-base/tasks/README.md` is the task dashboard the `task-dashboard` hook rewrites after every write under `knowledge-base/tasks/`, so criterion 9 counts it with this task's folder (decided without asking).

## Test seams

- `POST /graphql` through `TestClient(app)` against the real Postgres of the backend suite, the highest seam the backend has. It catches a wrong field or argument type, a key check that is too loose or too strict, a check that runs after the database read, a message that repeats the key, and a lost `DATABASE_UNAVAILABLE` code. It misses what Strawberry writes to the server log for each error, and a database that hangs without refusing, which `connect_timeout` in `apps/backend/app/db.py` covers.

## Replaced tests

## Measurement

## Screens

## Features to verify

## Risks

- Risk `high`: `apps/backend/app/graphql/schema.py` matches the `api` and `security` rows of the Review triggers table in `knowledge-base/CONVENTIONS.md:114-115`, and both are risky domains. The change adds an unauthenticated public read of any `app_meta` row, which the requirement accepts in Q2. A later row that holds a secret becomes public on the day it is written.
- Strawberry logs a traceback for every error it returns, including each `BAD_REQUEST` from the key check, as it already does for `DATABASE_UNAVAILABLE`. The traceback holds the query text, so an inline key reaches the log. A key is not a field on the never-log list in `knowledge-base/CONVENTIONS.md:51-57`. With no rate limiting, which the requirement leaves out, one caller can fill the log with invalid keys.
- `knowledge-base/ARCHITECTURE.md` still says "No folder exists yet" and "None, no code yet" for every boundary, although `apps/backend/app/graphql/`, `services/`, and `repositories/` exist. This task leaves the page as it is, and `/baozi-handover` may propose a patch.

## Rollback

Revert this task's code commit, the one that changes `schema.py` and adds `test_app_meta.py`. It removes `appMeta`, and no data, migration, or config changes with it.
