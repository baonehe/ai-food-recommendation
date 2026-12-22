# Progress on database-status-footer

> [!SUCCESS] Complete
> Created `2026-12-22` · Updated `2026-12-22` · Started at `561bdfbeab14bc285635148e4a150958f94865e1`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Add the `DatabaseStatus` query, generate its types, and show the four texts in a `DatabaseStatusFooter` component: loading, up, down, and unreachable for a GraphQL error, a failed request, no answer in 10 seconds, and an offline browser, with one request per check. Only `true` means up and only `false` means down. A null or missing `databaseReachable` and an unset API URL mean unreachable (AC6, AC7, AC8)
- [x] 2. Start each check 60 seconds after the previous one started while the tab is visible, send none while it is hidden, and on return check at once only when one is due, keeping the last result on screen meanwhile. After a check that was held longer than a cycle, start the next one 1 second after its result, and after a clock set back, wait no longer than 60 seconds. The return tests change `document.visibilityState` and dispatch `visibilitychange`, so they run the path a browser runs (AC9, AC11)
- [x] 3. Mark the footer as Vietnamese and its text as a polite live region, whose DOM does not change when a check returns the same status (AC12)
- [x] 4. Render the footer in the root layout, inside `Providers` and after the page, so every route and the 404 page has it. The same item guards the page: with `Page` and the footer under one `Providers` and a failing status check, the page still shows its schema version, and each query is sent once (AC6, AC8)
- [x] 5. Record the new files in the frontend architecture page, with `src/widgets/database-status/` as their R2 target, since routes may import widgets and not features. Record there that the footer keeps the result-object style, as the skeleton page does, because the last good answer would hide an outage. Add the test paths to the testing page. No test: documentation only

## Scope changes
<!-- Every path outside the plan's scope, with the reason: a file added to
     the scope after the fact, a reverted path, or a test path
     scope-check.sh allowed. See ${CLAUDE_PLUGIN_ROOT}/references/scope-check.md. An empty
     section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See the Asking table of ${CLAUDE_PLUGIN_ROOT}/context/core.md.
     /baozi-review reads this section, and the handover step of /baozi-build
     copies it into the summary. -->

- The tests advance fake timers 1 ms past a cycle or a timeout, because TanStack Query delivers a result on a 0 ms timer. To undo, edit `database-status-footer.test.tsx`
- The frontend architecture page puts the query document at `widgets/database-status/api/` and `layout.test.tsx` at `app/` as R2 targets. To undo, edit section 10 of `docs/architecture/frontend.md`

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

- simplify skipped: sharing `neverAnswer` and the sent-query check with `page.test.tsx` (outside the file scope)
- simplify skipped: moving `retry` and `networkMode` to the `QueryClient` defaults (changes `page.tsx` offline, outside the file scope)
- simplify skipped: `select` on `useQuery` (saves one re-render a minute with no DOM change)

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
