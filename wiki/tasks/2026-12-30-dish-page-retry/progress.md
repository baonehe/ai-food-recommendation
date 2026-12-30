# Progress on dish-page-retry

> [!SUCCESS] Complete
> Created `2026-12-30` · Updated `2026-12-30` · Started at `0634ab8f02a753b196e690e55ad5a68d96d4e705`

<!-- `baozi task-advance` writes the status line from state.yml, Complete once
     every breakdown item is ticked. Set Updated each time an item is ticked. Started at is the
     commit the implement step of /baozi-build began from; scope-check.sh
     reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. A failed load can be tried again on the page (AC1, AC2, AC3, AC4, AC6, AC7). Tests in `page.test.tsx`, code in `page.tsx`.
- [x] 2. Each failed retry is announced as a new alert (AC5). Tests in `page.test.tsx`, code in `page.tsx`, where `finished` becomes the `key` of the alert.
- [x] 3. The keyboard focus survives a retry (AC8). Tests in `page.test.tsx`, code in `page.tsx`.
- [x] 4. The route table says a failed load can be tried again (AC9). Test: `test_the_documents_hold_the_dish_page` asserts it on the `/dishes/[id]` row and keeps its other assertions. Text: the row of `docs/technical-design.md`.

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

- The heading and the missing-dish text take the focus through a ref callback, which React runs in the same commit that removes the button. The plan named a second layout effect. Both focus the element before the browser paints, and the callback needs no ref for each element type. To undo, read the ref in a `useLayoutEffect` of `Content`.
- The ref that records a lost focus is in `Content`, which stays mounted from one state to the next, so the component that holds the query passes one prop less. To undo, move it to `Dish`.
- `page.test.tsx` gained the helpers `pageOf` and `returnToTab`. `renderPage` and the earlier test of the tab's return now use them, so the same lines are not written twice. To undo, write the lines back into both.
- The tests press the button with the mouse event of `fireEvent.click`, as the plan says. Real keys are left to the live step.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it
     failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the wiki, plus the
     /baozi-wiki command that would fix it. Do not fix it inline. -->

- The test `moves the focus from the button to the dish the page asked for by itself` was flaky. It waited one timer turn after the tab's return, and React Query delivers the result of the page's own request in a later turn. It now waits for the heading. The test `keeps the same alert when the page's own request fails` could check before the result arrived, so it now waits for the text of a different failure. The code did not change.

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

- simplify skipped: 96 lines

## Debug

Round 1. Symptom: `getByRole("heading")` finds no heading after the tab's return.

- Command: `docker compose exec -T frontend npx vitest run src/app/dishes -t "asked for by itself"`, 20 times on the same code. Output: 15 passed, 5 failed with `Unable to find an accessible element with the role "heading"`.
- Hypothesis 1: the test checks before the page's own result is rendered. A reply 5 ms slower would then fail every time.
- Hypothesis 2: the focus code throws when the button goes. A failing run would then name that error, and the heading would be missing after a wait too.
- Hypothesis 3: another test leaves the tab unfocused. The test would then pass every time when it runs alone.

Correct hypothesis: 1 · Evidence: with the reply 5 ms slower the test failed 10 of 10 runs, and with `findByRole` it passed 10 of 10 with the same slow reply. With the normal reply, the whole file passed 30 of 30 runs. Hypothesis 3 is false, since the test also failed when it ran alone.

## Blocked on
<!-- Questions waiting on the user or the client. A line starting with retry: is a call to run again. -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
