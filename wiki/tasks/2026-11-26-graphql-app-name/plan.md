# Plan for graphql-app-name

> [!SUCCESS] Approved
> Created `2026-11-26` · Updated `2026-11-26` · Kind `feature` · Risk `high` · Requirement `211070706 5909`

<!-- Status: Draft until the user approves it · Approved once they do ·
     Superseded when /baozi-plan renames this file to plan.vN.md and writes a new one.
     Set Updated whenever this file changes.
     Kind: feature · fix · refactor · hotfix · perf · visual-parity.
     Requirement: what `plan-gate.sh --requirement-sum` printed for the
     requirement this plan answers. Once requirement.md changes, plan-gate.sh
     refuses the plan until /baozi-plan plans it again.
     Approved by: absent unless /baozi-task or /baozi-plan approved the plan without
     asking. It is `trusted` for a trivial or small plan at the trusted level,
     and `continuous` for a plan of a task a map approved for a continuous
     run links. plan-gate.sh refuses `trusted` unless autonomy-level.sh and
     task-size.sh agree, and `continuous` unless autonomy-level.sh and
     continuous-approval.sh agree. -->

## Agreed scope
<!-- What the user agreed to in /baozi-plan step 5, before any plan text:
     the files, the behavior in scope, and the behavior out of scope. It
     changes only with the user's new yes. Empty for a plan approved at the
     trusted or continuous level. -->

Files: the six files under **Files to touch**.

In scope: `AppInfo` gets `appName: String!` with the value `AI Food Recommendation`. The home page requests it and shows `App name: AI Food Recommendation` in its own `<p>` above the schema version line. A response missing `appName` or `dbSchemaVersion` shows the generic error. Tests and the regenerated `graphql.ts` come with it.

Out of scope: reading `appName` from the database or an environment variable, changing the FastAPI title or the frontend metadata title, making `dbSchemaVersion` independent of the database, editing `wiki/features/` or `wiki/operations/`, styling, translation, and an empty `appName`.

## Options considered

### Option A: constant in `schema.py`
Add `APP_NAME = "AI Food Recommendation"` beside `APP_VERSION`, a field `app_name: str` on `AppInfo`, and pass `app_name=APP_NAME` where the resolver builds `AppInfo`. The data shape is `AppInfo(app_name: str, db_schema_version: str)`, both non-null. The cost is one more literal that matches the frontend metadata title with no shared source.

### Option B: function in `services/app_info.py`
Add `get_app_name()` next to `get_schema_version()` and call it from the resolver. The cost is a function and an import for a value that never changes, and `APP_VERSION` already sets the precedent for a constant in `schema.py`.

### Recommendation
Option A, because the closest existing field, `appVersion`, reads a module constant in `schema.py` and a service function would add a layer for a literal.

## Breakdown
<!-- Ordered. Each item independently checkable. An item with nothing a test
     can check, such as configuration or documentation, ends with
     `No test: <reason>`, and final-check.sh does not ask for a failing run
     of it. -->

1. Backend returns `appName`. Tests in `test_app_info.py`: `{ appInfo { appName } }` returns `{"data":{"appInfo":{"appName":"AI Food Recommendation"}}}`, `{ appInfo { appName dbSchemaVersion } }` returns both fields, and with `unreachable_database` the query `{ appInfo { appName } }` returns only the code `DATABASE_UNAVAILABLE` with `data` null. Code: `APP_NAME` and `AppInfo.app_name: str` in `schema.py`, and `app_name=APP_NAME` in the `app_info` resolver.
2. Home page shows the app name. Update `APP_INFO_RESPONSE` in `page.test.tsx` to include `appName`, and add a test that `App name: AI Food Recommendation` and `Schema version: 1` are two separate `<p>` elements in that order. Code: add `appName` to `app-info.graphql` and to `APP_INFO_QUERY` in `page.tsx`, run `npm run codegen` against the backend from item 1 so `graphql.ts` has `appName`, add `appName: string` to the `value` state, and render the extra `<p>` above the schema version. The existing test that compares the sent query with `app-info.graphql` stays and must pass.
3. Page rejects a partial response. Tests in `page.test.tsx`: `{ data: { appInfo: { dbSchemaVersion: "1" } } }` and `{ data: { appInfo: { appName: "AI Food Recommendation" } } }` each show `Something went wrong` with `role="alert"` and no `App name:` or `Schema version:` text. Code: `toState` returns the `UNKNOWN_ERROR` state unless both `appName` and `dbSchemaVersion` are present.

## Files to touch

<!-- scope:begin -->
- apps/backend/app/graphql/schema.py
- apps/backend/tests/test_app_info.py
- apps/frontend/src/app/page.tsx
- apps/frontend/src/app/page.test.tsx
- apps/frontend/src/graphql/app-info.graphql
- apps/frontend/src/gql/graphql.ts
<!-- scope:end -->

## Patterns to mirror

- `apps/backend/app/graphql/schema.py:36`: a module constant beside the other constants, as `APP_VERSION` does.
- `apps/backend/app/graphql/schema.py:63-77`: the `AppInfo` type and the resolver that builds it.
- `apps/backend/tests/test_app_info.py:22-40`: the `unreachable_database` fixture and the shape of a query test with an exact JSON body.
- `apps/backend/tests/test_app_info.py:53-63`: the `DATABASE_UNAVAILABLE` test, whose assertions the new database-down test copies.
- `apps/frontend/src/app/page.tsx:24-36`: `toState`, where a missing field becomes the `UNKNOWN_ERROR` state.
- `apps/frontend/src/app/page.test.tsx:208-226`: the tests for a response with a missing or old field, which the partial-response tests copy.

## Blast radius

- `wiki/operations/setup.md:31`: the curl check selects only `dbSchemaVersion`. The change adds a field, so the expected output is the same.
- `.claude/skills/verify-ai-food-recommendation/SKILL.md:59`: the Doctor query selects `health` and `dbSchemaVersion` only. Unchanged by an additive field.
- `wiki/features/schema-version-page.md:23` and `.claude/skills/verify-ai-food-recommendation/SKILL.md:92`: the drive prints `document.body.innerText` and expects it to be `Schema version: 1`. After this change the page text is two lines, `App name: AI Food Recommendation` and `Schema version: 1`, so a whole-text comparison fails. The live step checks that the text contains `Schema version: 1` and `App name: AI Food Recommendation`. The feature page stays as the requirement says, so its expected result is stale until `/baozi-verify-features` updates it.
- `apps/frontend/src/gql/graphql.ts`: `AppInfoQuery` now requires `appName`, so the `satisfies { data: AppInfoQuery }` fixture must include it. Item 2 covers it, and `tsc --noEmit` in the `check:` line fails otherwise.
- No other file in the repository mentions `appInfo`, found with a repository-wide search.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`
- Questions the build may raise: Codegen needs the backend running at `http://localhost:8000/graphql`, which `docker compose up` provides, and the plan runs it after item 1 changes the schema.
- What the live drive of `schema-version-page` expects after the change: the page text contains both `App name: AI Food Recommendation` and `Schema version: 1`. The feature page is not edited, because the requirement puts `wiki/features/` out of scope. (decided without asking)

## Test seams

- Backend GraphQL endpoint through `TestClient`, as `test_app_info.py` does. It catches the field value, the field type, and the error code. It misses how the frontend reads the response.
- Frontend `Page` rendered with a stubbed `fetch`, as `page.test.tsx` does. It catches layout, order, and the error state. It misses whether the real backend returns `appName`.
- The live drive of `schema-version-page`. It catches a mismatch between the generated types and the running backend.

## Replaced tests
<!-- Refactor only. One line per deleted test, as
     - Waived: path/old.test.ts::case -> path/interface.test.ts::case
     test-gate.sh refuses a run below Baseline unless every deletion is
     here, and checks each replacement test file exists. The In /baozi-plan
     section of ${CLAUDE_PLUGIN_ROOT}/playbooks/refactor.md says when to list one. Empty
     otherwise. -->

## Measurement
<!-- Only when Kind is perf: the command that measures the slowness, what
     number it prints, and the number it must reach. The test step of
     /baozi-build runs it on the base commit and on the branch. plan-gate.sh refuses a perf plan while
     this is empty. Leave it empty otherwise. -->

## Screens
<!-- Only when Kind is visual-parity: one line per screen that must look the
     same after the change, with its viewport size, such as
     `- /checkout at 1280x800`. The test step of /baozi-build captures each on
     the base commit and on the branch. plan-gate.sh refuses a visual-parity plan while this is
     empty. Leave it empty otherwise. -->

## Features to verify
<!-- One line per feature, as `- `<name>``, the file name of its
     wiki/features/ entry without .md. test-gate.sh refuses a
     listed feature that lacks a passing success row or a passing failure
     row. /baozi-plan step 8 says which features to list. Empty otherwise. -->

- `schema-version-page`

## Risks
<!-- What could break that is not in the file list above. -->

Risk is `high` because `schema.py` sits under `/graphql/` and holds `@strawberry.` types, which the project's review triggers map to the `api` and `security` domains, and `risky-domains.txt` lists both. The change itself adds one non-null field and exposes a public constant, no user input.

- A client that selects `appName` against an older backend gets `BAD_REQUEST`. Only this frontend calls the API, and both deploy from this repository.
- `npm run codegen` rewrites the whole of `graphql.ts` from the live schema. A backend that is not on this branch produces a different file. The diff of `graphql.ts` should add `appName` and nothing else.
- Test: the backend test for item 1 fails with `BAD_REQUEST` before the code and passes after it.

## Rollback
<!-- If this turns out wrong after merge, how is it undone? -->

Revert the one commit. The change adds a field and a line and touches no data, so nothing else needs undoing.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
