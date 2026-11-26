# Summary of graphql-app-name

> [!NOTE] Draft
> Created `2026-11-26` · Updated `2026-11-26` · Kind `feature` · Risk `high`

<!-- Status: Draft until the PR is merged · Merged once it is. Merged closes
     the task. Set it back to Draft to reopen it. Set Updated whenever this
     file changes. -->

## What changed

`AppInfo` gets a non-null field `appName` that returns the constant `APP_NAME = "AI Food Recommendation"` from `schema.py`, next to `APP_VERSION`. The home page requests `appName` in its existing query and shows it in its own `<p>` above the schema version line. `toState` returns the generic error state when either `appName` or `dbSchemaVersion` is missing.

```text
Query.appInfo
  AppInfo(app_name=APP_NAME, db_schema_version=get_schema_version())
Page
  toState -> value | error
  <p>App name: ...</p>
  <p>Schema version: ...</p>
```

Read closely `apps/backend/app/graphql/schema.py` and `apps/frontend/src/app/page.tsx`. `apps/frontend/src/gql/graphql.ts` is generated, and its diff adds `appName` and nothing else.

## Why

The client asked for the app name on the GraphQL `appInfo` query and on the home page. Without it the page cannot show which app the schema version belongs to.

## Acceptance criteria

- [x] With the database running, the query `{ appInfo { appName } }` returns `{"data":{"appInfo":{"appName":"AI Food Recommendation"}}}`. · Evidence: `test_app_info_returns_the_app_name`, and the live API drive in `wiki/tasks/2026-11-26-graphql-app-name/live/api-appname-response.json`
- [x] With the database running, the query `{ appInfo { appName dbSchemaVersion } }` returns both fields. · Evidence: `test_app_info_returns_the_app_name_with_the_schema_version`, and `wiki/tasks/2026-11-26-graphql-app-name/live/api-appname-dbschema-response.json`
- [x] With the database stopped, any query that selects `appInfo`, including `{ appInfo { appName } }`, returns `data` null and error code `DATABASE_UNAVAILABLE`, as it does today. · Evidence: `test_app_name_query_reports_database_unavailable_when_the_database_is_down`, and `wiki/tasks/2026-11-26-graphql-app-name/live/api-appname-db-down-response.json`
- [x] With a healthy backend, the home page shows two `<p>` elements in this order: `App name: AI Food Recommendation`, then `Schema version: <value>`. · Evidence: `shows the app name above the schema version as two paragraphs`, and `wiki/tasks/2026-11-26-graphql-app-name/live/app-name-ok.txt`
- [x] The query in `apps/frontend/src/graphql/app-info.graphql`, the query string in `apps/frontend/src/app/page.tsx`, and the generated `apps/frontend/src/gql/graphql.ts` all include `appName`. · Evidence: `sends the AppInfo document that codegen typed` for the first two, and `npx tsc --noEmit` through the `satisfies { data: AppInfoQuery }` fixture for `graphql.ts`
- [x] When the response has `appInfo` but no `appName`, or has `appName` but no `dbSchemaVersion`, the page shows `Something went wrong. Try again in a moment.` with `role="alert"`. · Evidence: `shows a generic message and no app info when appInfo lacks appName` and `... lacks dbSchemaVersion`
- [x] The loading text and the database-unavailable message are unchanged. · Evidence: `announces Loading… as a status while the request is pending`, `shows a message written from the error code and no raw error text`, and `wiki/tasks/2026-11-26-graphql-app-name/live/app-name-db-down.txt`
- [x] Backend tests cover the first three criteria, and frontend tests cover the fourth to sixth. The `APP_INFO_RESPONSE` fixture in `page.test.tsx` includes `appName`. The full suite passes. · Evidence: `baozi full-check` printed `full suite: pass`, and the fixture in `apps/frontend/src/app/page.test.tsx`

## Tests

The scoped run passed 32 tests: `docker compose exec -T backend uv run pytest tests/test_app_info.py` ran 14 and `docker compose exec -T frontend npm test -- src/app/page.test.tsx` ran 18.

- full suite pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`)
- lint pass (`docker compose exec -T backend uv run ruff check && docker compose exec -T backend uv run ruff format --check && docker compose exec -T backend uv run mypy app && docker compose exec -T frontend npm run lint && docker compose exec -T frontend npm run format:check && docker compose exec -T frontend npx tsc --noEmit`)
- typecheck not recorded
- build pass (`docker compose exec -T frontend npm run build`)

Not tested: a response that lacks `appName` or `dbSchemaVersion` was tested with a stubbed `fetch` only, because the real backend cannot produce it. A frontend from this branch against a backend without `appName` was not run.

## Evidence

Live check of `schema-version-page`, driven on the isolated `verify-food` stack with `Reached: screenshot`:

- Success: the page text was `App name: AI Food Recommendation` and `Schema version: 1`, in two `<p>` elements in that order. Evidence: `wiki/tasks/2026-11-26-graphql-app-name/live/app-name-ok.txt` and `app-name-ok.png`.
- Failure: with the database stopped, the page showed `The database is unavailable. Try again in a moment.` in one `<p role="alert">` and no `App name:` or `Schema version:` text. Evidence: `wiki/tasks/2026-11-26-graphql-app-name/live/app-name-db-down.txt` and `app-name-db-down.png`.
- Three `curl` drives against `/graphql` passed, as the Acceptance criteria list above.

## Merge danger

- `wiki/operations/setup.md:31`: the curl check selects only `dbSchemaVersion`. The change adds a field, so the expected output is the same.
- `.claude/skills/verify-ai-food-recommendation/SKILL.md:59`: the Doctor query selects `health` and `dbSchemaVersion` only. Unchanged by an additive field.
- `wiki/features/schema-version-page.md:23` and `.claude/skills/verify-ai-food-recommendation/SKILL.md:92`: the drive prints `document.body.innerText` and expects it to be `Schema version: 1`. After this change the page text is two lines, `App name: AI Food Recommendation` and `Schema version: 1`, so a whole-text comparison fails. The live step checks that the text contains `Schema version: 1` and `App name: AI Food Recommendation`. The feature page stays as the requirement says, so its expected result is stale until `/baozi-verify-features` updates it.
- `apps/frontend/src/gql/graphql.ts`: `AppInfoQuery` now requires `appName`, so the `satisfies { data: AppInfoQuery }` fixture must include it. Item 2 covers it, and `tsc --noEmit` in the `check:` line fails otherwise.
- No other file in the repository mentions `appInfo`, found with a repository-wide search.

## Handover checklist

- [x] Acceptance criteria · Evidence: all 8 lines above are ticked with a test or a live drive
- [x] Lint, type check, tests, build · Evidence: `baozi full-check` printed `full suite: pass`, `lint: pass`, `build: pass`, and the type check runs inside the lint command through `npx tsc --noEmit`
- [x] Architecture, design system, API contract · Evidence: `review.md` is `Cleared` with no open 🔴 finding
- [x] Tests for new behavior · Evidence: three backend tests and three frontend tests cover the new field, the two paragraphs, and the two partial responses
- [x] Secrets · Evidence: `git status --porcelain` lists no `.env` file, and the diff holds one public constant and no key
- [ ] Documentation · Not verified: `wiki/features/schema-version-page.md` still describes a one-line page. The requirement puts `wiki/features/` out of scope, so the patch under **Wiki updates** is deferred

## How to check

- High risk: read **What changed** and **Evidence**, read closely the files **Merge danger** names, go through every line of **Handover checklist**, and run the feature once yourself.

## Decisions made without asking

- Ran `docker compose up -d --wait` because no container was running. Undo with `docker compose down`.
- Ran codegen as `docker compose exec -T -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`. The frontend container cannot reach the backend at `localhost:8000`, which is the default in `codegen.ts`. The `graphql.ts` diff adds `appName` and nothing else.
- Ran the two changed test files instead of the command `baozi test-command --scoped` printed, which targeted `test_health` and a `-t` filter with host paths. Details are in `test-report.md`.
- Stopped the dev stack with `docker compose down` before the second live drive, because its `next dev` held `apps/frontend/.next/dev/lock` and blocked the isolated verify stack. Restart it with `docker compose up -d --wait`.
- Formatted `page.test.tsx` with Prettier after the first test edit, as `format:check` requires. Only whitespace changed.
- Reverted `apps/frontend/next-env.d.ts` with `git restore` after `npm run build` rewrote its two imports from `.next/dev/types` to `.next/types`. Rerunning the build rewrites it again.

## Wiki updates

Deferred to `/baozi-wiki`:

- `wiki/features/schema-version-page.md:5` and `:9`: say the page shows `App name: AI Food Recommendation` above `Schema version: 1`.
- `wiki/features/schema-version-page.md:23`: change the expected result from the text `Schema version: 1` to the two lines `App name: AI Food Recommendation` and `Schema version: 1`.
- `.claude/skills/verify-ai-food-recommendation/SKILL.md`: `/baozi-verify-features` updates the expected page text there.

## Rollback

Two-way. Revert the one commit. The change adds a field and a line and touches no data, so nothing else needs undoing.

## Deployment

None.

## After merge

Deploy the backend before the frontend. The new page treats a missing `appName` as an error, and an older backend rejects the query with `BAD_REQUEST`. No deployment exists yet, so this applies once one does.

## Open items

- Danger: Before rollout, deploy the backend before the frontend, because the new page treats a missing `appName` as an error and an older backend rejects the query with `BAD_REQUEST`.
- Danger: `apps/frontend/src/app/page.tsx:33` (review 🟡) requires `appName`, so a frontend from this branch served against a backend without the field shows only the generic alert and loses the `Schema version` line that works today.
- Danger: `apps/frontend/src/app/page.tsx:31` (review 🟢) checks `appName` only with `== null`, so a non-string `appName` in a malformed response would throw in React instead of showing the generic alert.
- Test Result: `apps/backend/tests/test_app_info.py:89-99` (review 🟢) repeats the body of the older database-down test and could be one parametrized test.
- Test Result: `wiki/features/schema-version-page.md` and the `verify-` skill still expect the one-line page text, so `/baozi-verify-features` fails on a whole-text comparison until the deferred patch lands.
- Test Result: `apps/frontend/next-env.d.ts` is tracked and `npm run build` rewrites it, so every full check dirties the tree. Stop tracking it or add it to `.gitignore`.

## Related

None
