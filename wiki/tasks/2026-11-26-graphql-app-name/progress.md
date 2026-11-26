# Progress on graphql-app-name

> [!SUCCESS] Complete
> Created `2026-11-26` · Updated `2026-11-26` · Started at `29e25339ffdcfacc8c3cab4945dd12625a2ff8c3`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Backend returns `appName`. Tests in `test_app_info.py`: `{ appInfo { appName } }` returns `{"data":{"appInfo":{"appName":"AI Food Recommendation"}}}`, `{ appInfo { appName dbSchemaVersion } }` returns both fields, and with `unreachable_database` the query `{ appInfo { appName } }` returns only the code `DATABASE_UNAVAILABLE` with `data` null. Code: `APP_NAME` and `AppInfo.app_name: str` in `schema.py`, and `app_name=APP_NAME` in the `app_info` resolver.
- [x] 2. Home page shows the app name. Update `APP_INFO_RESPONSE` in `page.test.tsx` to include `appName`, and add a test that `App name: AI Food Recommendation` and `Schema version: 1` are two separate `<p>` elements in that order. Code: add `appName` to `app-info.graphql` and to `APP_INFO_QUERY` in `page.tsx`, run `npm run codegen` against the backend from item 1 so `graphql.ts` has `appName`, add `appName: string` to the `value` state, and render the extra `<p>` above the schema version. The existing test that compares the sent query with `app-info.graphql` stays and must pass.
- [x] 3. Page rejects a partial response. Tests in `page.test.tsx`: `{ data: { appInfo: { dbSchemaVersion: "1" } } }` and `{ data: { appInfo: { appName: "AI Food Recommendation" } } }` each show `Something went wrong` with `role="alert"` and no `App name:` or `Schema version:` text. Code: `toState` returns the `UNKNOWN_ERROR` state unless both `appName` and `dbSchemaVersion` are present.

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- Ran `docker compose up -d --wait` because no container was running. Undo with `docker compose down`.
- Ran codegen as `docker compose exec -T -e GRAPHQL_SCHEMA_URL=http://backend:8000/graphql frontend npm run codegen`. The frontend container cannot reach the backend at `localhost:8000`, which is the default in `codegen.ts`. The `graphql.ts` diff adds `appName` and nothing else.
- Ran the two changed test files instead of the command `baozi test-command --scoped` printed, which targeted `test_health` and a `-t` filter with host paths. Details are in `test-report.md`.
- Stopped the dev stack with `docker compose down` before the second live drive, because its `next dev` held `apps/frontend/.next/dev/lock` and blocked the isolated verify stack. Restart it with `docker compose up -d --wait`.
- Formatted `page.test.tsx` with Prettier after the first test edit, as `format:check` requires. Only whitespace changed.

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

- simplify skipped: 19 lines
- `wiki/ARCHITECTURE.md`, `wiki/README.md`, and `wiki/tasks/README.md` were already modified in the working tree before this build started. They are not part of this task, and the 19 lines above leave them out.

## Blocked on
<!-- Questions waiting on the user or the client. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
