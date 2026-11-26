# Progress on graphql-app-name

> [!SUCCESS] Complete
> Created `2026-11-26` · Updated `2026-11-26` · Started at `4d826e57fc1fd93d41a6434cb992d3ca38addf44`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Write `apps/backend/tests/test_graphql_app_name.py` with `test_app_name_returns_the_app_name` (status 200, body `{"data": {"appName": "AI Food Recommendation"}}`) and `test_app_name_returns_when_the_database_refuses_connections` (same body under the `unreachable_database` fixture). Run `docker compose exec -T backend uv run pytest tests/test_graphql_app_name.py` and see both fail with a `BAD_REQUEST` error.
- [x] 2. In `apps/backend/app/graphql/schema.py`, add `APP_NAME: str = "AI Food Recommendation"` and `Query.app_name(self) -> str` that returns it. Run the two tests and see them pass.
- [x] 3. Add `appName` to `apps/frontend/src/graphql/app-info.graphql`, start the backend, and run `npm run codegen` with `GRAPHQL_SCHEMA_URL` set, so `apps/frontend/src/gql/graphql.ts` gets `appName: string` in `Query` and `AppInfoQuery`. No test: the codegen drift step in CI (`ci.yml:36-39`) checks the file against the schema.
- [x] 4. In `apps/frontend/src/app/page.test.tsx`, add `appName: "AI Food Recommendation"` to `APP_INFO_RESPONSE` and add these tests, then run `docker compose exec -T frontend npm test` and see the new ones fail.
  - `shows the app name directly above the schema version`: the element with text "App name: AI Food Recommendation" has the element with text "Schema version: 1" as its `nextElementSibling`.
  - `shows no app name while loading`: while the request is pending, `queryByText(/App name/)` is null.
  - `shows no app name and a generic message when the response has no appName`: the response `{ data: { appInfo: { dbSchemaVersion: "1" } } }` gives the alert "Something went wrong" and no "App name" text.
  - `shows no app name when the request fails`: the response with `errors` and `DATABASE_UNAVAILABLE` gives the alert and no "App name" text. This extends the existing error test with one assertion.
  - The existing two-page test also expects `getAllByText("App name: AI Food Recommendation")` to have length 2.
- [x] 5. In `apps/frontend/src/app/page.tsx`, change `APP_INFO_QUERY` to `"query AppInfo { appInfo { dbSchemaVersion } appName }"`, give the `value` state an `appName`, make `toState` return `UNKNOWN_ERROR` when `result.data.appName` is null or missing, and return `<p>App name: {state.appName}</p>` before the schema version `<p>` inside a fragment. Run the frontend tests and see them pass, including the test that compares the sent query with `app-info.graphql`.
- [x] 6. Run the full suites, ruff, mypy, eslint, the format check, and `tsc --noEmit` as listed under Tests, and see them pass. No test: the item only runs the existing suites and linters, so it adds no behavior for a failing test to cover.
- [x] 7. Add the line `.verify/` to `.gitignore`, after the line `docs/review/`. Run `git status --porcelain -uall` and see no `.verify/` path, then run `baozi scope-check . 2026-11-26-graphql-app-name` and see it exit 0. No test: the item edits one ignore rule, which no suite in the project covers, and `git status` and `scope-check` are its check.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

- `apps/frontend/next-env.d.ts`: reverted with `git restore`. `npm run build` in `full-check` rewrote its two import paths from `.next/dev/types` to `.next/types`, and the task does not need that change. The build rewrites the file on every `full-check`, so the file was reverted a second time after `baozi build-next` ran it again.

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- The test step ran the two changed test files, one command per backend and frontend half, because `baozi test-command --scoped` printed a joined example line from `wiki/operations/commands.md` with the file paths appended, which does not run. Undo: rerun the test step with another command.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify skipped: 22 lines. The count leaves out `wiki/ARCHITECTURE.md`, `wiki/README.md`, and `wiki/tasks/README.md`, which were already modified before the task started.

## Blocked on
<!-- Questions waiting on the user or the client. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
