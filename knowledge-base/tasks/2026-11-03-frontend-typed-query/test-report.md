# Test report for 2026-11-03-frontend-typed-query

> [!SUCCESS] Pass
> Created `2026-11-05` · Updated `2026-11-05` · Command `docker compose exec frontend npm test` · Tests run `14`

## Result

14 passed, 0 failed, in 1 test file (`src/app/page.test.tsx`). Vitest 5.1.0 ran inside the running `frontend` container in 931ms. No Compose service was started, restarted, or recreated.

`docker compose exec -T frontend npx tsc --noEmit` exited 0 with no output, so the page matches the generated `AppInfoQuery` type. The plan names this check under **Test seams**.

`docker compose exec -T backend uv run pytest`, the full suite that `knowledge-base/operations/commands.md` records, passed 9 of 9 in 2.69s with `db` running.

The run covers the uncommitted working tree, which changes `src/app/page.test.tsx` and `src/lib/graphql-client.ts`. Since the last report, `postQuery` creates an `AbortController` for each call, aborts the fetch after 10 seconds, and clears the timer in a `finally` block. An aborted fetch returns `NETWORK_ERROR`. One new test covers it, so the count rose from 13 to 14. Both files are in the plan's file scope.

The test command comes from `plan.md` under **Answered up front**. `knowledge-base/operations/commands.md` records only the backend suite as the full-suite command and has no frontend entry, so the two files do not agree. This report does not change either one.

## Failures

## Baseline

## Replaced tests

## Base run

## Measurement

## Visual diff

## Browser check

Reached: browser. The `mcp__chrome-devtools__*` tools are not in this session, so the check ran in headless Chromium through a Playwright script from the `webapp-testing` skill, against the running services on ports 1001 and 1011. The script was deleted afterwards.

- Real backend and database. `http://localhost:1001/` rendered `Schema version: 1`, and the page body held that line alone. The page sent one `POST http://localhost:1011/graphql` with body `{"query":"query AppInfo { appInfo { schemaVersion } }"}`, which returned 200.
- Error path, with the GraphQL route fulfilled in the browser as `data: null` and one error with `extensions.code` `DATABASE_UNAVAILABLE`. The page rendered `The database is unavailable. Try again in a moment.` and did not show the raw message `Database unavailable`.
- Timeout path, with the GraphQL route intercepted and never answered. The page showed `Loading...` at 0.3s and still showed no error text 5s later. It rendered `Something went wrong. Try again in a moment.` at 10.6s after navigation, which matches the 10 second limit. The page sent no second request.
- Console, in all three runs. One React DevTools info message and `[HMR] connected`. No error, no warning, and no page error.
- Not driven in the browser. The unset `NEXT_PUBLIC_API_URL` case, because the container sets it to `http://localhost:1011/graphql`. The two unit tests for it passed.

## Live check

<!-- live:begin -->
<!-- live:end -->

## Findings

- `plan.md` lists no features under **Features to verify**, so no live check ran.
- The new timeout test advances the fake clock by 30 seconds, so it passes for any limit up to 30 seconds. The browser run is the only evidence that the limit is 10 seconds.
- The generated-file staleness risk in the plan is not tested. Neither `tsc` nor the unit tests would catch a backend schema change that nobody codegens.
- The Playwright script printed a `CancelledError` traceback when it closed the browser with the intercepted request still pending. It came from the script's teardown, not from the app.
