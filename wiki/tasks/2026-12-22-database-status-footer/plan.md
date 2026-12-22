# Plan for database-status-footer

> [!SUCCESS] Approved
> Created `2026-12-22` · Updated `2026-12-22` · Kind `feature` · Risk `high` · Requirement `150551856 5127`

<!-- `baozi task-advance` writes the status line from state.yml, Approved once
     the user approves the plan. Set Updated whenever this file changes. -->

> [!SUMMARY]
> A new footer component in the root layout asks the backend for the database status with TanStack Query, with checks starting 60 seconds apart. The frontend is the only code that changes.

## Agreed scope

The user answered "yes to both" to this scope and to the test command:

- Create `apps/frontend/src/graphql/database-status.graphql`, `apps/frontend/src/app/database-status-footer.tsx`, `apps/frontend/src/app/database-status-footer.test.tsx`, and `apps/frontend/src/app/layout.test.tsx`
- Modify `apps/frontend/src/app/layout.tsx`, `apps/frontend/src/gql/graphql.ts`, and `apps/frontend/src/gql/gql.ts`
- Modify `docs/architecture/frontend.md` and `wiki/TESTING.md`
- In scope: the four texts of the spec on every page and the 404 page; one attempt per check, with starts 60 seconds apart while the tab is visible; a check at once on return to the tab when one is due; `lang="vi"` on the footer, and a screen reader that speaks only when the status changes
- Out of scope: the backend, `page.tsx`, `providers.tsx`, `graphql-client.ts`, CSS, a new dependency, a "check again" button, and the Feature-Sliced Design move

## Options considered

Both options use one data shape. A finished check is `{ status: "up" | "down" | "unreachable", tookMs: number }`, and no finished check yet means loading. The footer text is a lookup from that status, with no separate flags.

### Option A: TanStack Query with an interval derived from the last check

A client component in the root layout calls `useQuery`:

- `queryFn` calls `request(DatabaseStatusDocument, {})`, maps the answer to a status, and measures `tookMs` with `Date.now()`
- `refetchInterval` and `staleTime` share one function, which returns `60_000 - tookMs` held between `1_000` and `60_000`
- `retry: false` and `networkMode: "always"` give one attempt, also when the browser is offline

TanStack Query restarts its interval when a result arrives, so subtracting the time the check took makes checks start 60 seconds apart. The shared value also makes a return to a hidden tab check at once only when a check is due.

The floor of 1 second covers a check that a sleeping computer or a frozen tab held for longer than a cycle. The next one starts almost at once, and the interval never reaches 0, which TanStack Query reads as no interval. The ceiling covers a system clock set back during a check.

Cost: a reader must know that the interval counts from the result, so the test has to pin it.

### Option B: a hook of our own with `setTimeout` and `visibilitychange`

A `useEffect` runs the check, schedules the next one from its start time, and listens for `visibilitychange`.

Cost: it rewrites the timer, visibility, in-flight, and unmount handling that TanStack Query already has, and it sits beside the way `page.tsx` fetches.

### Recommendation

Option A, because TanStack Query already pauses in a hidden tab and shares an in-flight check, so only one small function is ours. A plain `refetchInterval: 60_000` is not enough: with a check that takes 8 to 10 seconds, starts drift to about 70 seconds apart and AC9 fails.

## Breakdown

1. Add the `DatabaseStatus` query, generate its types, and show the four texts in a `DatabaseStatusFooter` component: loading, up, down, and unreachable for a GraphQL error, a failed request, no answer in 10 seconds, and an offline browser, with one request per check. Only `true` means up and only `false` means down. A null or missing `databaseReachable` and an unset API URL mean unreachable (AC6, AC7, AC8)
2. Start each check 60 seconds after the previous one started while the tab is visible, send none while it is hidden, and on return check at once only when one is due, keeping the last result on screen meanwhile. After a check that was held longer than a cycle, start the next one 1 second after its result, and after a clock set back, wait no longer than 60 seconds. The return tests change `document.visibilityState` and dispatch `visibilitychange`, so they run the path a browser runs (AC9, AC11)
3. Mark the footer as Vietnamese and its text as a polite live region, whose DOM does not change when a check returns the same status (AC12)
4. Render the footer in the root layout, inside `Providers` and after the page, so every route and the 404 page has it. The same item guards the page: with `Page` and the footer under one `Providers` and a failing status check, the page still shows its schema version, and each query is sent once (AC6, AC8)
5. Record the new files in the frontend architecture page, with `src/widgets/database-status/` as their R2 target, since routes may import widgets and not features. Record there that the footer keeps the result-object style, as the skeleton page does, because the last good answer would hide an outage. Add the test paths to the testing page. No test: documentation only

## Proof

- AC6 → `apps/frontend/src/app/layout.test.tsx::renders the page and then the database status footer`, `apps/frontend/src/app/database-status-footer.test.tsx::shows checking and then the database as working`, and a live drive of `/` and an unknown URL
- AC7 → `apps/frontend/src/app/database-status-footer.test.tsx::shows the database as disconnected when databaseReachable is false`, and a live drive with the database stopped
- AC8 → `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable after one attempt`, one case each for a GraphQL error, a failed request, no answer in 10 seconds, an offline browser, and a null `databaseReachable`, `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable and sends nothing when the API URL is unset`, `apps/frontend/src/app/layout.test.tsx::keeps the page working when the status check fails`, and a live drive with the backend stopped
- AC9 → `apps/frontend/src/app/database-status-footer.test.tsx::starts a check 60 seconds after the previous one started when checks take 8 seconds`, `apps/frontend/src/app/database-status-footer.test.tsx::keeps the last status during a check and then follows the database down and up again`, and a live drive that stops and starts the database
- AC11 → `apps/frontend/src/app/database-status-footer.test.tsx::checks at once on return to a tab hidden for more than 60 seconds`, with one case for a working database and one for an unreachable server, `apps/frontend/src/app/database-status-footer.test.tsx::checks again 1 second after a check that was held longer than 60 seconds`, `apps/frontend/src/app/database-status-footer.test.tsx::waits for the cycle on return to a tab hidden for less than 60 seconds`, and a live drive that hides the tab for more than 60 seconds and returns, once with the backend running and once with it stopped
- AC12 → `apps/frontend/src/app/database-status-footer.test.tsx::announces a changed status politely in Vietnamese` and `apps/frontend/src/app/database-status-footer.test.tsx::changes nothing in the live region when the status stays the same`

## Constraints met

- C1 → no file under `apps/backend/` is in scope, and the frontend only reads the existing field (item 1)
- C2 → one lookup holds the four texts, and the tests compare them in full (item 1)
- C3 → the interval derived from `tookMs`, `retry: false`, and TanStack Query's visibility check, which does not depend on window focus (item 2)
- C4 → `lang="vi"` on the footer and `role="status"` on its text (item 3)
- C5 → TanStack Query and `request` are already installed and used, and the footer has no style (item 1)
- C6 → the footer is a sibling after the page with its own query key, `page.tsx` and its tests do not change, and a test renders the page beside a failing footer (item 4)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/frontend/src/graphql/database-status.graphql`: the new query document
- `apps/frontend/src/gql/graphql.ts`: regenerated by codegen
- `apps/frontend/src/gql/gql.ts`: regenerated by codegen
- `apps/frontend/src/app/database-status-footer.tsx`: the footer component
- `apps/frontend/src/app/database-status-footer.test.tsx`: its tests
- `apps/frontend/src/app/layout.tsx`: renders the footer on every page
- `apps/frontend/src/app/layout.test.tsx`: proves the layout holds the page and the footer, and that a failing footer leaves the page working
- `docs/architecture/frontend.md`: the new files in the R2 table and the test list
- `wiki/TESTING.md`: the frontend test paths
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/app/page.tsx:8-42`: the state type, the mapping from `QueryResult`, and the `useQuery` call around `request`
- `apps/frontend/src/lib/graphql-client.ts:14-45`: every failure comes back as `{ code }` and never throws, and the 10 second timeout is the default
- `apps/frontend/src/graphql/app-info.graphql:1-5`: a query document
- `apps/frontend/src/app/page.test.tsx:22-52`: rendering under a fresh `QueryClient`, stubbing `fetch` and the API URL, and resetting `focusManager`
- `apps/frontend/src/app/page.test.tsx:110-133`: fake timers and a request that never answers. The schedule tests must also fake `setInterval`, `clearInterval`, and `Date`
- `.github/workflows/ci.yml:38-42`: the codegen command, which needs the backend running

## Blast radius

The change is safe because of one fact: TanStack Query restarts its interval at each result and shares a check in flight, so our function keeps starts 60 seconds apart. It reached rung 4. A throwaway script ran the installed query-core 5.105.3 with 600 ms standing for 60 seconds:

| Case | Gaps between starts, in ms |
| --- | --- |
| Checks of 80 ms, standing for 8 seconds | 602, 601, 599, 601 |
| Hidden from 0.2 to 2.5 cycles | 1502, the moment of return, then 601 |
| Hidden from 0.2 to 0.6 cycles | 601 |
| First check held for 2 cycles | 1210, then 600 and 599 |

The script set `focusManager` by hand and used no React and no browser. The tests of item 2 and the live drive cover those.

- `apps/frontend/src/app/page.tsx`: shares the `QueryClient` and the generated types. It keeps its own query key, and codegen only adds a document. Checked by reading; its tests render without the layout, so their counts of requests and status elements hold
- `apps/frontend/src/app/providers.tsx`: unchanged, and the footer sits inside it for the `QueryClient`. Checked by reading
- No file imports `apps/frontend/src/app/layout.tsx`; Next.js applies it to every route and to the default 404 page. Checked by search, and the 404 page by the live drive
- Backend: one more public read per visible tab per minute, each reaching the database. Checked against `apps/backend/app/services/database_status.py:8-9,36-49`, which caps concurrent checks at 4 per event loop and each check at 8 seconds

## Answered up front

- Base: `dev`
- Critique: when the computer sleeps or the tab freezes during a check, the return waits for that check, so AC11 can take about 21 seconds and a false "Không liên lạc được máy chủ" may show first → kept: the user accepted it as rare and self-correcting
- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`

## Test seams

- The rendered footer with `fetch` stubbed and timers faked: catches wrong texts, retries, drift, and hidden-tab behavior. Misses CORS, the real schema, and real browser visibility
- The layout rendered to static markup: catches a footer missing from the layout. Misses the 404 page and hydration
- The live drive in a browser: catches those misses. It is run by hand and does not guard later changes

## Replaced tests

## Abuse cases

- The backend replies with an error that carries a raw message, and the footer shows only its own fixed text → item 1
- A backend that fails or hangs draws one request per check and no retries, so open tabs do not flood it → item 1
- A visitor switches tabs back and forth quickly, and no check starts before one is due → item 2

## Risks

- Riskiest: item 2, because the schedule rests on when TanStack Query restarts its interval, which a script proved on query-core 5.105.3 but not yet through React or in a real browser tab
- The branch starts from `dev`, which holds SL1, and `main` does not. A pull request to `main` before SL1 merges would show both
- When one merge to `main` ships both slices, Vercel may finish before Render. Until the new backend is live, the old one answers with a GraphQL error and every visitor reads "Không liên lạc được máy chủ". It ends at the next check after the Render deploy, and lasts if that deploy fails. Releasing SL1 to `main` first avoids it
- No log records "Không liên lạc được máy chủ", since only the browser knows it. A database outage shows in the backend's warning line from SL1, once per failed check
- A check in flight when the computer sleeps or the tab freezes delays the check on return, so AC11 can take about 21 seconds instead of 15. The user accepted this exception
- A sleeping Render backend shows as unreachable until the next check (K3)
- An open tab may keep the free Render backend awake, which the user accepted (K3)
- The footer has no style until M5 (K1)
- Only the footer is marked Vietnamese, and the page stays declared English (K2)
- Risk is `high` because `baozi risk-areas` puts the `/graphql/` path in the security domain. The change itself only reads a public field, and a revert removes the footer

## Rollback

Two-way. Revert the commit: no data, schema, or public contract changes.

## Related

- [Requirement](requirement.md)
- [health-status spec](../../specs/health-status.md)
- [Frontend architecture](../../../docs/architecture/frontend.md)
