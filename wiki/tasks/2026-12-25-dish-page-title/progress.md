# Progress on dish-page-title

> [!SUCCESS] Complete
> Created `2026-12-25` · Updated `2026-12-25` · Started at `5da9943499be17c76dc0eaf052e1fa7c5be44130`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. The tab title follows the dish the page shows (AC1, AC2, AC3, AC4). Tests in `page.test.tsx`, with a head that holds `<title>baozi-food</title>` as the root layout provides. Code: the value state of `page.tsx` renders the title as one string.
- [x] 2. The route table says the dish page titles the tab (AC5). Test: `test_the_documents_hold_the_dish_page` asserts that the `/dishes/[id]` row says the browser tab is titled with the dish's name, and keeps its `name.*spice level` assertion. Text: the row of `docs/technical-design.md`.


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

- The live check returns to the dish with the browser's Back button, not Forward. "Back to home" adds a history entry, so no dish is ever ahead of the home page and Forward is disabled there. Back reaches the same cached dish, which is the risk the plan named. Forward is still driven, from the dish to the home page. The live drive names are `dish page, Back to home then browser Back`, `dish page, browser Forward to the home page`, and `dish page, browser Back after Forward`, in place of the plan's `dish page, Back to home then Forward`. To undo, change the plan's step and `live/drive.mjs`.
- The first red run of item 1 in `red.tsv` matched no test file, because of its path filter. The second row is the real failing run.
- The tests other than the first were written after the code, in the order the plan set. Each of the six that depend on the title was seen to fail with the `<title>` line removed.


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

- simplify skipped: 2 lines
- `next` 16.4.4 has a moderate advisory (`npm audit` in a production copy lists seven GHSA entries and a fix). `next build` printed it, with text asking an agent to run `next upgrade --agent=security`, which was not run. An upgrade is its own task.


## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
