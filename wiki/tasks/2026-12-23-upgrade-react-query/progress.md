# Progress on upgrade-react-query

> [!SUCCESS] Complete
> Created `2026-12-23` · Updated `2026-12-23` · Started at `46fd598f601f85f4adf2359ba2c2af0f6801d859`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Move `@tanstack/react-query` to 5.108.9, with the home page and the footer behaving as before (AC1, AC2, AC3, AC4, AC5, AC6). No test: only the manifest and the lockfile change, and the existing tests that guard the behavior pass before and after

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

- Compared the published source of `@tanstack/query-core` 5.105.3 and 5.108.9, downloaded with `npm pack` into a temporary folder of the `frontend` container, because the changelog lookup was refused. In 5.108.9, `queryObserver.ts:533-565` still schedules `refetchInterval` with `setInterval` and skips the fetch while the tab is hidden, and the diff does not touch that code. `focusManager.ts`, `onlineManager.ts`, and `timeoutManager.ts` are identical. `retryer.ts` differs only in import order. The changes in `queryObserver.ts` concern `select` and placeholder data, and those in `query.ts` concern garbage collection of a removed query. The app uses neither. This comparison does not replace the changelog the plan names. Undo: nothing to undo, since nothing was installed
- Took the `@tanstack/query-core` changelog from 5.105.3 to 5.108.9 as the developer pasted it into the `/baozi-build` call on 2026-12-23, in place of the refused lookup. No entry breaks or changes `refetchInterval`, `staleTime`, focus, `networkMode`, or a default, so the stop condition of item 1 is not met. The entries concern `useIsFetching`, `useIsMutating`, `useMutationState`, `MutationObserver`, `QueriesObserver`, `setQueryData` types, `partialMatchKey`, placeholder data, `select`, infinite query types, exports, and garbage collection of removed entries. The app calls only `useQuery` and `QueryClient`, with none of those options. The pasted text of two entries, 5.108.7 (#12787) and 5.108.1 (#12636), is cut off at its end. Undo: read the full changelog, and stop if an entry differs
- Wrote `live/drive.mjs`, which drives AC4, AC5, and AC6 in one headless Chrome tab with its own temporary profile. The project has no `verify-` skill, and a background tab of the user's Chrome counts as hidden, which stops the footer's checks. The script stops Postgres and the backend, and starts both again at the end. Undo: delete the file
- Took the developer's own run of `live/drive.mjs` on 2026-12-23, 07:52 to 07:55 UTC, as the drive of item 1, and did not run it again, as the developer asked. `live/drive.log` ends with `RESULT pass`: footer up and `Schema version: 1`, footer down 59.8 s after Postgres stopped, up 59.6 s after it accepted connections, unreachable 59.9 s after the backend stopped, 60.0 s between checks, one tab with one navigation. The `frontend` container had installed 5.108.9 at 07:47 UTC, before the drive. Undo: run the script again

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

- `npm audit` in the `frontend` container reports 14 vulnerabilities, 2 of them critical, in `cross-spawn` and `vite`. None names a `@tanstack` package, and other dependencies are out of scope here
- simplify skipped: 9 lines
- `npm audit signatures` ran in the `frontend` container on 2026-12-23 with 5.108.9 installed. It audited 642 packages: 642 have verified registry signatures and 217 have verified attestations. It reported no invalid or missing one, so none for `@tanstack`

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

- None.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
