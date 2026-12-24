# Review of dish-back-home-link

> [!SUCCESS] Cleared
> Created `2026-12-24` · Updated `2026-12-24` · Skills `code-review` · Reviewer `baozi-code-reviewer` · Round `4` · Commit `bf13ec70e7ad97de4e9460cc826252d90bb0e841` · Tree `4a173a6d6fa5f193ffb1d27ebb56069364ec70df`

<!-- `baozi task-advance` writes the status line from state.yml, Cleared once no
     🔴 below is unticked. review-gate.sh reads the checkboxes, not that line.
     Set Updated on rewrite.
     Reviewer names the agent that wrote this review, baozi-code-reviewer when
     /baozi-review dispatched it. Only a task:n-a review says none.
     Round counts the /baozi-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran. Tree is the working tree as it stood then, from
     review-delta.sh --snapshot, and the next round diffs from it, so
     uncommitted fixes do not stay in every later delta. A review.md with
     no Tree diffs from Commit. -->

## 🔴 Blocking
<!-- Must be fixed before the handover step of /baozi-build. One task-list
     item per finding, each starting with the domain in parentheses, then
     file:line, e.g.
     `- [ ] (security-review) file:line: finding`. Tick to
     `- [x] (security-review) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     source that raised the finding, one of code-review, security-review,
     spec, and standards, and /baozi-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (code-review) apps/frontend/src/app/dishes/[id]/page.tsx:74: `Link` is the app's first client-side navigation and keeps the one `QueryClient` of `apps/frontend/src/app/providers.tsx:7` alive between pages, while `request` returns a failure as data and `staleTime` is `Infinity` on line 67 and on `apps/frontend/src/app/page.tsx:32`, so a visitor who opens `/dishes/7` while the API is down, follows "Back to home", and returns with the browser's Back button within 5 minutes, after the API has recovered, still sees the old alert with no new request, and the home page reached again through the link shows its cached `appInfo` failure the same way, until a reload; fix: give `staleTime` on line 67 a function that returns `0` for a `{ code }` result and `Infinity` otherwise, as `apps/frontend/src/app/database-status-footer.tsx:47` already passes a function, and leave the home page's line, which C2 keeps out of this task, to `unwrap` in M6 · fixed in round 1 · raised in round 1
- [x] (code-review) apps/frontend/src/app/dishes/[id]/page.tsx:67-68: the new `staleTime` marks a cached failure stale, which starts a request on mount, but `data` still holds that failure and line 77 renders it from `toState(data)` until the reply lands, so a visitor who saw the alert on `/dishes/7` while the API was down and returns after it recovered sees the old alert again, announced as `role="alert"` with no sign that a request is running, for as long as the reply takes, up to the 10 s of `DEFAULT_TIMEOUT_MS` in `apps/frontend/src/lib/graphql-client.ts:12`, before the dish replaces it, and the test at `apps/frontend/src/app/dishes/[id]/page.test.tsx:225-229` passes either way because it looks for the alert only after the heading is found; fix: read `isFetching` from `useQuery` beside `data` and pass `undefined` to `toState` on line 77 while a result whose status is not `value` is being fetched, so the page shows the "Loading…" status, and add a test whose second request stays pending and expects that status and no alert · fixed in round 2 · raised in round 2
- [x] (code-review) apps/frontend/src/app/dishes/[id]/page.tsx:72: `askingAgain` is true during every fetch of a result that is not a dish, not only the refetch on mount, while lines 67-68 keep such a result stale and React Query's default `refetchOnWindowFocus` asks again each time the tab becomes visible, so a visitor reading the alert "This dish does not exist." on `/dishes/404` who switches to another tab and comes back sees line 79 replace it with the status "Loading…" and then render it again, announced as `role="alert"` a second time, on every return to the tab and for up to the 10 s of `DEFAULT_TIMEOUT_MS` in `apps/frontend/src/lib/graphql-client.ts:12` while the API is down, where before this fix the alert stayed in place during that request; fix: read `isFetchedAfterMount` from `useQuery` beside `isFetching` and add `&& !isFetchedAfterMount` to line 72, so only the refetch on mount shows the status, or set `refetchOnWindowFocus: false` on the query, and add a test that shows the alert, makes the tab visible again as `showTab` of `apps/frontend/src/app/database-status-footer.test.tsx:68-77` does while the second request stays pending, and expects the alert to stay · fixed in round 3 · raised in round 3

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-wiki command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- the refetch when the tab becomes visible again, and whether the App Router unmounts the dish page on the browser's Back button, in a browser: the round 3 fix is read from the code, from line 399 of `queryObserver.js` of @tanstack/query-core in the frontend container, and from the new test at `apps/frontend/src/app/dishes/[id]/page.test.tsx:251-267`, and no command of `wiki/operations/commands.md` drives a browser
- the full test suite: `code-review` ran `npm test -- "src/app/dishes/[id]/page.test.tsx"` in the frontend container, which passed with 26 of 26 tests, and `npx tsc --noEmit`, `npm run lint`, and `npm run format:check`, which were clean

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
