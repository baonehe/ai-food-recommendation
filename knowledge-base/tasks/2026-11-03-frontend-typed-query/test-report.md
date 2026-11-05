# Test report for 2026-11-03-frontend-typed-query

> [!SUCCESS] Pass
> Created `2026-11-05` · Updated `2026-11-05` · Command `docker compose exec frontend npm test` · Tests run `11`

## Result

11 passed, 0 failed, in 1 test file (`src/app/page.test.tsx`). Vitest 5.1.0 ran inside the running `frontend` container.

`docker compose exec frontend npx tsc --noEmit` exited 0 with no output, so the page matches the generated `AppInfoQuery` type. The plan names this check under **Test seams**.

The command comes from `plan.md` under **Answered up front**. `knowledge-base/operations/commands.md` records only the backend suite as the full-suite command and has no frontend entry, so the two files do not agree. This report does not change either one.

## Failures

None.

## Baseline

## Replaced tests

## Base run

## Measurement

## Visual diff

## Browser check

Reached: code only. The `mcp__chrome-devtools__*` tools are not in this session. `browser-mcp-check.sh` found the configuration in `/home/baotdg/.claude.json`, but the server is not live here, so no page was opened in a browser and no console or network panel was read. This is not a browser pass.

What the HTTP checks showed instead, against the running services:

- `GET http://localhost:3000/` returned 200. The server-rendered HTML holds the `Loading...` state. The result state is drawn in the browser after the query runs, so curl cannot show it.
- `POST http://localhost:8000/graphql` with `{ appInfo { schemaVersion } }` returned 200 with `data: null` and one error, `Database unavailable`, `extensions.code` `DATABASE_UNAVAILABLE`.

## Live check

<!-- live:begin -->
<!-- live:end -->

## Findings

- The Compose `db` container is stopped on purpose, because another project uses its port. The backend therefore answers `appInfo` with `DATABASE_UNAVAILABLE`. The success path of the page, which shows `schemaVersion` from a real query, was not observed on the running app. Only the mocked fetch in `page.test.tsx` covers it.
- The error path through the running backend was not observed in a browser either. The response above shows the code the page maps to its error message, and the unit tests cover that mapping.
- `plan.md` lists no features under **Features to verify**, so no live check ran.
- To close the gap, run `/b-test` again once `db` is running and a browser tool is available.
