# Summary of graphql-app-meta

> [!NOTE] Draft
> Created `2026-11-18` · Updated `2026-11-18` · Kind `feature` · Risk `high`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`Query` in `apps/backend/app/graphql/schema.py` gets the field `appMeta(key: String!): String`. A resolver checks the key against `[a-z0-9_]{1,64}` with `re.fullmatch` before it calls the existing repository `app.repositories.app_meta.get_value`, so an invalid key answers `BAD_REQUEST` with the fixed message `Invalid key` and no database read. An `OperationalError` from the read answers `DATABASE_UNAVAILABLE`, copied from the `app_info` resolver. `apps/backend/tests/test_app_meta.py` is new and holds 19 test cases against the real Postgres of the backend suite.

```text
Query.app_meta(key)
  APP_META_KEY_PATTERN.fullmatch(key) is None -> GraphQLError BAD_REQUEST "Invalid key"
  app_meta.get_value(key) -> str | None
    OperationalError -> GraphQLError DATABASE_UNAVAILABLE
```

Read closely `schema.py:85-94` for the order of the check and the read, and `test_app_meta.py:79-87`, which walks every string of the decoded body to show an invalid key is never echoed.

## Why

The project owner needs to read `app_meta` values over GraphQL, and the API had no field for it. An invalid key must be refused before any database read, so a bad request never costs a connection.

## Acceptance criteria

- [x] `POST /graphql` with `{ appMeta(key: "schema_version") }` returns HTTP 200 with no `errors`, and `data.appMeta` equals the `value` of the `schema_version` row in `app_meta`. · Evidence: `test_app_meta_returns_the_value_of_the_schema_version_row` passed in `docker compose exec backend uv run pytest`
- [x] `POST /graphql` with `{ appMeta(key: "no_such_key") }` returns no `errors` and `data.appMeta` `null`. · Evidence: `test_app_meta_returns_null_for_a_missing_key` passed
- [x] A key of 64 characters from `a` to `z`, `0` to `9`, and `_` passes the check and returns `null` when no row has it. · Evidence: `test_app_meta_accepts_a_64_character_key` passed
- [x] Each of these keys returns `data.appMeta` `null` and `errors[].extensions.code` equal to `["BAD_REQUEST"]`: `""`, a 65-character key, `"Schema_version"`, `"schema-version"`, `"schema version"`, `"schema_version\n"`, and `"١"`, the Arabic-Indic digit one. · Evidence: `test_app_meta_rejects_an_invalid_key` passed for all 7 keys
- [x] No `BAD_REQUEST` response for an invalid key contains the key it was sent. · Evidence: `test_app_meta_rejects_an_invalid_key` passed, and its `strings_in` walk checks every key and value of the decoded body
- [x] With `DATABASE_URL` pointing at a database that refuses connections, an invalid key still returns `BAD_REQUEST`, which shows the check ran before any database read. · Evidence: `test_app_meta_rejects_an_invalid_key_before_reading_the_database` passed for all 7 keys
- [x] With `DATABASE_URL` pointing at a database that refuses connections, `{ appMeta(key: "schema_version") }` returns `errors[].extensions.code` equal to `["DATABASE_UNAVAILABLE"]`, and the response holds no password or host from the URL. · Evidence: `test_app_meta_reports_database_unavailable_without_exception_text` passed, and `test_app_meta_reports_database_unavailable_when_a_lock_blocks_the_query` passed for the lock case
- [x] The whole backend suite passes, and `ruff check`, `ruff format --check`, and `mypy app` exit 0. · Evidence: `docker compose exec backend uv run pytest` printed `54 passed`, `ruff check` printed `All checks passed!`, `ruff format --check` printed `17 files already formatted`, and `mypy app` printed `Success: no issues found in 6 source files`, all in this handover run
- [x] `git diff --name-only` against the commit this task starts from lists only paths under `apps/backend/`, this task's folder, and `knowledge-base/tasks/README.md`. · Evidence: `git diff --name-only 843fde4` listed `apps/backend/app/graphql/schema.py`, `apps/backend/tests/test_app_meta.py`, seven files in this task's folder, and `knowledge-base/tasks/README.md`

## Tests

Command: `docker compose exec backend uv run pytest && docker compose exec frontend npm test`. Backend: 54 passed, of which `tests/test_app_meta.py` ran 19. Frontend: 14 passed. The frontend half of the `check:` line in `operations/commands.md` also exited 0 (`npm run lint`, `npm run format:check`, `npx tsc --noEmit`).

Not tested:

- What Strawberry writes to the server log for each error, because no test reads the log.
- A database that hangs without refusing. `connect_timeout` in `apps/backend/app/db.py` covers it, and no test hangs a connection.
- A non-string key such as `{ appMeta(key: Schema_version) }`. The reviewer read the code and did not run it.
- A production build, because `operations/commands.md` records none yet.

## Evidence

None recorded.

## Merge danger

The change adds one field to `Query` and changes nothing that exists. The one fact the change is safe because of: a `GraphQLError` the resolver raises with a `code` keeps that code through `CodedErrors`, and an invalid key returns before `get_value` runs. Rung 4. A throwaway probe outside the repo ran with `apps/backend/.venv` and Strawberry 0.339.1, the version `apps/backend/uv.lock:619-620` pins. It used the real `CodedErrors` from `schema.py` and a `Query` with the planned resolver, its database call replaced by a list append. The schema printed `appMeta(key: String!): String`. `Schema_version` and `""` returned `data` `{"appMeta": None}` and `[("Invalid key", {"code": "BAD_REQUEST"})]`, and the list held only `schema_version`. `{ appMeta }` returned `BAD_REQUEST` for the missing argument.

- `apps/backend/app/main.py:7` is the only importer of `app.graphql.schema`. It mounts the schema and does not read its fields. Rung 2, by search.
- `apps/backend/app/services/app_info.py:7` is the only caller of `get_value`, and `get_value` does not change. Rung 2, by search.
- `apps/frontend/codegen.ts:4` reads the schema from the live endpoint. An added field changes no selected type, so `apps/frontend/src/gql/graphql.ts` keeps its content until a codegen run. That run already fails today on `schemaVersion` in `apps/frontend/src/graphql/app-info.graphql:3`, which `2026-11-17-graphql-db-schema-version` left stale on purpose. Rung 2, by reading the files.
- No `schema.graphql`, snapshot, or whole-schema test exists in either app, so nothing pins the full schema shape. Rung 2, by search.

## Handover checklist

- [x] Acceptance criteria · Evidence: all 9 criteria above are ticked, each with a passing test or command output
- [x] Lint, type check, tests, build · Evidence: backend `ruff check`, `ruff format --check`, `mypy app`, and `pytest` (54 passed), frontend `npm run lint`, `npm run format:check`, `npx tsc --noEmit`, and `npm test` (14 passed) all exited 0 in this run. Build: Not verified, because `operations/commands.md:21-24` records no build command
- [x] Architecture, design system, API contract · Evidence: `review.md` status Cleared, `review-gate.sh` exited 0, and no 🔴 finding is open. The project text names `/b-review`, and the command that ran is `/baozi-review`
- [x] Tests for new behavior · Evidence: `appMeta` has a hit, a miss, a 64-character key, 7 invalid keys, 7 invalid keys with an unreachable database, an unreachable database, and a lock timeout, 19 cases in `tests/test_app_meta.py`
- [x] Secrets · Evidence: `git diff --name-only 843fde4` lists no `.env` file. A search of the code diff for `password`, `secret`, `token`, `api_key`, and `BEGIN` hits only `UNREACHABLE_URL` in `test_app_meta.py`, a fake URL with the password `hunter2`, copied from `test_app_info.py`
- [ ] Documentation · Not verified: `ARCHITECTURE.md` and `CONVENTIONS.md` do not describe a resolver that calls a repository, the `BAD_REQUEST` rule, or the public read of `app_meta`. The patches below are deferred to `/baozi-knowledge`

## Decisions made without asking

- The seven `test_app_meta_rejects_an_invalid_key_before_reading_the_database` cases passed before `appMeta` existed, because an unknown field also answers `BAD_REQUEST`. Plan item 2 said every test fails. Kept the test. After item 3 the key check moved below the database read for one run, all seven cases failed with `DATABASE_UNAVAILABLE`, and the check went back above the read. Undo: delete the test.

## Knowledge base updates

All three patches are deferred to `/baozi-knowledge`. No broken `Source:` pointer exists. No `api/` or `domain/` page exists, so no patch targets one.

1. `knowledge-base/ARCHITECTURE.md`, section "The layers, top to bottom". Replace the line `No folder exists yet. The paths below are the agreed plan.` with `The folders apps/backend/app/graphql/, services/, and repositories/ exist. The ai/ and models/ folders do not, and their paths are the agreed plan.` In the boundaries table, replace `None, no code yet` in the first row with `Query.app_meta in apps/backend/app/graphql/schema.py calls the repository app.repositories.app_meta.get_value directly with no service, because the read holds no business logic. It also checks the key pattern before any read.`
2. `knowledge-base/CONVENTIONS.md`, section "Where an internal error becomes a response, and whether its message reaches the user". After the first paragraph add `A resolver that refuses its own input raises a GraphQLError with the code BAD_REQUEST and a fixed message that does not repeat the input. A database that refuses the connection or times out a lock answers DATABASE_UNAVAILABLE.` Source: `apps/backend/app/graphql/schema.py`.
3. `knowledge-base/CONVENTIONS.md`, the list that ends with `No secret and no .env file is committed.` Add the bullet `No secret goes into the app_meta table, because the GraphQL field appMeta reads any key with no authentication.` Source: `requirement.md` Q2 of this task.

## Rollback

Two-way. Revert this task's code commit, the one that changes `schema.py` and adds `test_app_meta.py`. It removes `appMeta`, and no data, migration, or config changes with it.

## Deployment

None.

## Open items

- Danger: `appMeta` reads any `app_meta` row with no authentication, so a later row that holds a secret becomes public the day it is written (`requirement.md` Q2, `plan.md` Risks). Patch 3 above records the rule.
- Danger: `schema.py:86` is a sync resolver with a blocking database read on the event loop, so a locked or slow `app_meta` stalls other requests for up to 2 s, 5 s, or 3 s (`app/db.py:16-18`). `app_info` has the same shape, and a fix for both needs its own task. Found by reading, not reproduced (`review.md` 🟡).
- Danger: a non-string key such as `{ appMeta(key: Schema_version) }` fails graphql-core validation, and `CodedErrors.anonymise_error` keeps that message, so the `BAD_REQUEST` repeats the key. Criterion 5 covers string keys only, and `/baozi-task` decides whether this case counts. Found by reading, not reproduced (`review.md` 🟡).
- Danger: Strawberry logs a traceback for each error, including each `BAD_REQUEST`, and the traceback holds the query text. With no rate limiting, one caller can fill the log with invalid keys (`plan.md` Risks).
- Test Result: `test_app_meta.py:92` asserts only the `BAD_REQUEST` code, and an unknown field answers the same code, so it passed before `appMeta` existed (`review.md` 🟡).
- Test Result: the status callout in `progress.md:3` and `implement.status` in `steps.yml` still say In progress, although every breakdown item is ticked (`review.md` 🟡).
- Test Result: not verified, the build, because `operations/commands.md` records no build command.
- Test Result: not verified, the Documentation row of the Handover checklist, until `/baozi-knowledge` applies the three deferred patches.
- Test Result: `schema.py:92` copies the `OperationalError` mapping of `schema.py:58-63`, and one rule in `CodedErrors.anonymise_error` would replace both once a third database field arrives (`review.md` 🟢).
- Test Result: `schema.py:9` imports the module `app_meta` under the same name as the method `Query.app_meta`, and the method body relies on Python resolving the name to the module (`review.md` 🟢).
- Test Result: `test_app_meta.py:24` copies the `client` and `unreachable_database` fixtures and `UNREACHABLE_URL` again, and a shared `tests/conftest.py` is a separate task (`review.md` 🟢).
- Test Result: `test_app_meta.py:120` calls `admin.dispose()` outside a `finally`, and the admin engine has no `lock_timeout` (`review.md` 🟢).
- Test Result: `progress.md:46` says this change is not committed, but checkpoint commit `60cab3d` holds `schema.py` and `test_app_meta.py` (`review.md` 🟢).
- Test Result: the literal `'{ appMeta(key: "schema_version") }'` repeats at `test_app_meta.py` lines 60, 104, and 119 (`review.md` 🟢).
- Test Result: `[error["extensions"]["code"] for error in body["errors"]]` repeats at `test_app_meta.py` lines 84, 97, 107, and 123 (`review.md` 🟢).
