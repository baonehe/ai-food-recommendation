# Progress on dish-back-home-link

> [!SUCCESS] Complete
> Created `2026-12-24` · Updated `2026-12-24` · Started at `bf13ec70e7ad97de4e9460cc826252d90bb0e841`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Show the link with the dish. In the `value` state, render a `Link` of `next/link` with `href="/"` and the text "Back to home", in a paragraph before the heading. The test renders an existing dish and expects exactly one element of role `link`, named "Back to home", with the attribute `href` equal to `/`, beside the heading and the spice level line. The item ends with a run in the browser against the local stack: open `/dishes/<id>` of a dish in the local database, follow the link, and the home page shows at the address `/` (AC1, AC2)
- [x] 2. Show the link in every other state. Move the link out of the `value` return, so the page renders it before the content of every state. One test expects the single link while the request is pending, with a status whose whole text is "Loading…". `expectOnlyAlert` changes to expect the single link, an alert whose whole text is the given text, and a page whose whole text is "Back to home" followed by that text, so every missing-dish and failure case that calls it checks the link and still rejects a raw error text, a dish name, or a spice level (AC3, AC4)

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

- The trusted autonomy level approved the plan without asking, because the plan is small. To undo it, set the plan back to Draft and run `/baozi-plan`.
- The browser run of item 1 uses `live/drive.mjs`, a script that starts `google-chrome --headless` with a temporary profile, as the project owner asked. The local database holds no dish, so the script inserts one restaurant (id 990001, code `tmp-dish-back-home-link`) and one dish (id 990010) and deletes both when it ends. To undo it, delete the `live/` folder.
- Item 1's test also checks the whole text of the page, "Back to home", the name, then the spice level line, so it fails when the link moves after the heading. To undo it, remove that one assertion.
- Item 2 was built while item 1 waited for its browser run, because the stop gate asked for every item that can be finished. Item 1 stays unticked until the run passes.
- The four returns moved into a `Content` component in the same file, so `Page` renders the link once before it. To undo it, inline `Content` back into `Page`.
- `expectOnlyAlert` and the pending test compare the whole `textContent` of the alert and the status with `toBe`, because `toHaveTextContent` matches a substring and would pass with the link inside either. To undo it, restore `toHaveTextContent`.
- The developer ran all five groups of `live/drive.mjs` and said not to run it again, so this session did not run the retry. It read the five logs, each ending `RESULT pass` at 02:32 UTC, after the page edit, and took them as the browser run of item 1. To undo it, run the script again for each group.
- The owner answered Q1 of fix round 1: fix the cached failure on the dish page now, test first, and leave the home page to M6. `staleTime` keeps a shown dish forever and marks every other result stale, so a reply with a null dish asks again too, which the review's fix did not name. To undo it, restore `staleTime: Infinity`.
- Fix rounds 2 and 3 follow from Q1. The page shows "Loading…" only for the request a mount starts over a cached result that is not a dish. A request the tab starts on coming back into view keeps the alert on screen. To undo it, drop `isFetching` and `isFetchedAfterMount` from the page.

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

- simplify skipped: 21 lines

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

- None.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
