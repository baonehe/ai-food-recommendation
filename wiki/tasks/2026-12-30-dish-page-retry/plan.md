# Plan for dish-page-retry

> [!SUCCESS] Approved
> Created `2026-12-30` · Updated `2026-12-30` · Kind `feature` · Risk `low` · Requirement `1576070977 5472`

<!-- `baozi task-advance` writes the status line from state.yml, Approved once
     the user approves the plan. Set Updated whenever this file changes.
     Requirement: the checksum of the requirement this plan answers, which
     `baozi task-advance` writes when the plan is approved. Once requirement.md
     changes, plan-gate.sh refuses the plan until /baozi-plan plans it again.
     Approved by: absent unless /baozi-task approved the plan without asking. -->

## Agreed scope

The user answered "yes" on 2026-12-30 to: "Đồng ý, dùng đúng 4 file này."

- Files, none of them new: `apps/frontend/src/app/dishes/[id]/page.tsx`, `apps/frontend/src/app/dishes/[id]/page.test.tsx`, `docs/technical-design.md`, `tests/test_ci_workflow.py`
- In scope: "Thử lại cho hai lỗi tải món, không giới hạn số lần, và không gửi trùng request"
- In scope: "Báo lại mỗi lần thử thất bại, kể cả khi câu lỗi giống lần trước"
- In scope: "Giữ focus trên nút, hoặc chuyển focus sang kết quả khi nút biến mất"
- Out of scope: "Backend, trang chủ, footer và các câu lỗi đang có"
- Out of scope: "Tự động thử lại (M6) và thiết kế hình ảnh (M5), nên nút sẽ có kiểu mặc định của trình duyệt"
- Out of scope: "Đổi cách trang tự tải lại khi người dùng quay về tab"

## Options considered

### Option A: a retry state of its own

The four states of the page stay as they are. Beside them the page keeps one small state for the retry, `{ running: boolean; finished: number }`:

| Moment | `running` | `finished` |
| --- | --- | --- |
| No press yet | `false` | `0` |
| A press | `true` | unchanged |
| The attempt ends, with any result | `false` | plus 1 |

A press calls `refetch({ cancelRefetch: false })`, which joins a request that already runs. The button reads its text from `running`. The alert takes `finished` as its `key`, so each attempt that fails mounts a new alert, and a request the page sends by itself does not.

Cost: one state the page must reset for another dish. The part of the page that holds the query gets `key={id}`, so another dish starts from the first row of the table.

### Option B: read the button from `isFetching`

The button reads "Trying…" whenever the query fetches, with no state of our own.

Cost: the page also fetches by itself when its tab becomes visible again. The button would then change and be announced on every return to the tab, which the requirement leaves out of scope and which round 3 of the dish-back-home-link review removed for the alert. A second failure with the same text would also leave the alert untouched, so AC5 fails.

### Recommendation

Option A, because only a state of its own can tell an attempt the person started from one the page started. → DEC-4

## Breakdown

1. A failed load can be tried again on the page (AC1, AC2, AC3, AC4, AC6, AC7). Tests in `page.test.tsx`, code in `page.tsx`.
   - Shape first: the retry state of option A, and a component that holds the query and the retry state with `key={id}`. `Page` keeps the "Back to home" link and reads `params`.
   - The error state renders the alert, then a `<button type="button">` inside a `<p role="status">`. The button stays mounted from one attempt to the next. While `running` is true it has `aria-disabled` and its handler returns early. It never gets `disabled`, which would drop the keyboard focus.
   - Fails first: each of the two error texts comes with one button "Try again". A press keeps the error text, shows "Trying…" in the status, and sends one request with the same id. The attempt then ends with the dish and its tab title, with the text of a new failure and "Try again", or with the missing-dish text and no button.
   - Fails first: two presses send one request. A press while the page's own request on the tab's return runs sends none, and the button reads "Trying…" until that request ends.
   - Fails first: dish 7 fails, its retry stays pending, and the mounted page moves to dish 8, which fails too. The button reads "Try again" with no `aria-disabled`, and a press sends one request with id 8. The late answer of dish 7 changes nothing. This test must fail without `key={id}`.
   - Guards in this item: no button while loading, with a dish, or with the missing-dish text. On the tab's return the button keeps reading "Try again".
   - `expectOnlyAlert` takes the button into the exact body text for the two error texts, and keeps the body without a button for the missing dish.
2. Each failed retry is announced as a new alert (AC5). Tests in `page.test.tsx`, code in `page.tsx`, where `finished` becomes the `key` of the alert.
   - Fails first: a second failure with the same text mounts a new alert element, and a third press works.
   - The order on screen: a failure with another text never shows the old text in the new alert. The test records every DOM change with a `MutationObserver` and lets the answer arrive outside `act`, under `waitFor`, because `act` holds back the renders in between. An assertion on the final text alone proves nothing here.
   - Guard in this item: when the page's own request fails on the tab's return, the alert element stays the same one.
3. The keyboard focus survives a retry (AC8). Tests in `page.test.tsx`, code in `page.tsx`.
   - The button's layout effect cleanup checks whether the button is `document.activeElement` when it is removed, and records it in a ref of the component that holds the query. That component's layout effect then focuses the heading or the missing-dish text, each with `tabIndex={-1}`.
   - Fails first: with the focus on the button, a retry that brings the dish puts the focus on the heading, and one that finds no dish puts it on the missing-dish text. The same holds when the page's own request brings the dish.
   - Guards in this item: the focus stays on the button while it reads "Trying…" and after a failure. A focus on "Back to home" stays there. A first load moves no focus.
   - Live check: a new `live/drive.mjs` in this task's folder makes the browser refuse the dish request, then lets it through. It reaches the button with Tab and presses it with Enter and with Space, as real key events through `Input.dispatchKeyEvent`. It reads the button, the page's own status, and the focused element, and leaves out the footer, which has a status too.
4. The route table says a failed load can be tried again (AC9). Test: `test_the_documents_hold_the_dish_page` asserts it on the `/dishes/[id]` row and keeps its other assertions. Text: the row of `docs/technical-design.md`.

## Proof

- AC1 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows an alert and no dish when the request fails with %s`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows an alert and no dish when the reply holds %s`, and the live drive `dish page, a failed load`
- AC2 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows no Try again button while the page shows %s`
- AC3 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::keeps the error text and announces Trying… while a retry runs`, and the live drive `dish page, a failed load`
- AC4 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the dish and its title when a retry succeeds`, and the live drive `dish page, a retry that succeeds`
- AC5 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::announces each failed retry as a new alert and can be pressed again`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::never shows the old error text in the new alert`, and the live drive `dish page, a retry that fails`
- AC6 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the missing-dish text and no button when a retry finds no dish`
- AC7 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::sends one request for two presses`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::joins the request the page sent by itself`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::starts another dish with no retry running`
- AC8 → `apps/frontend/src/app/dishes/[id]/page.test.tsx::keeps the focus on the button during and after a failed retry`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::moves the focus from the button to %s`, `apps/frontend/src/app/dishes/[id]/page.test.tsx::leaves a focus outside the button where it is`, and the live drive `dish page, the keyboard`
- AC9 → `tests/test_ci_workflow.py::DishPageDocsTest::test_the_documents_hold_the_dish_page`

## Constraints met

- C1 → no file under `apps/backend/` is in the file list, and the retry sends the query the page already sends (item 1)
- C2 → `refetch`, `useState`, `useRef`, and `useLayoutEffect` come from installed packages, and the tests use `fireEvent` of the installed Testing Library (items 1 to 3)
- C3 → the two new texts are "Try again" and "Trying…" (item 1)
- C4 → the alert keeps reading its text from `messageFor`, and the existing tests answer with "raw detail" and check the exact body text (item 1)
- C5 → a native button, the status and alert roles, the new alert of each failure, and the focus rules (items 1 to 3)
- C6 → `error-messages.ts` is not in the file list, and the existing tests keep their expected texts (item 1)

## Open questions answered

## Files to touch

<!-- scope:begin -->
- `apps/frontend/src/app/dishes/[id]/page.tsx`: the retry state, the button, and the focus
- `apps/frontend/src/app/dishes/[id]/page.test.tsx`: the tests of the retry and the focus, and the button in `expectOnlyAlert`
- `docs/technical-design.md`: the route table row names the retry
- `tests/test_ci_workflow.py`: the assertion on that row
<!-- scope:end -->

## Patterns to mirror

- `apps/frontend/src/app/dishes/[id]/page.tsx:11-15`: the tagged state type, which stays as it is
- `apps/frontend/src/app/dishes/[id]/page.tsx:44-61`: the component that renders each state, where the error state gains the button
- `apps/frontend/src/app/dishes/[id]/page.tsx:73-74`: the rule that shows "Loading…" only before the first result of a mount, which a retry must leave alone
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:27-71`: the fake replies, `renderPage`, and `expectOnlyAlert`
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:253-269`: the return to the tab, to copy for the request the page sends by itself
- `apps/frontend/src/app/dishes/[id]/page.test.tsx:386-405`: another id on the mounted page
- `tests/test_ci_workflow.py:168-173`: the assertions on the route table row
- `wiki/tasks/2026-12-25-dish-page-title/live/drive.mjs`: the latest live drive of this page. It sends no key and refuses no request, so item 3 adds both

## Blast radius

None: only `page.test.tsx` imports the page, and the shared `error-messages.ts` and `graphql-client.ts` are not in the file list. The live drives under `wiki/tasks/` are records of earlier tasks, and no check runs them.

## Answered up front

- Tests: `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`, and `python3 tests/test_ci_workflow.py` for the documents
- Base: `dev`
- Questions the build may raise: four, each with its answer below
  - jsdom does not turn Enter or Space into a click. The tests press with `fireEvent.click`, and the live drive covers the keys.
  - `react-hooks/refs` and `react-hooks/set-state-in-effect` are errors in this project. Read and write the ref only in effects, and set the retry state only in the press handler.
  - Does the retry use `unwrap` or the automatic retries of `docs/architecture/frontend.md`? No, M6 brings both.
  - What does the button look like? The browser's default, until M5 brings the design tokens.

## Test seams

- The page component in jsdom with a faked `fetch`: catches the texts, the roles, the number of requests, the new alert element, and the focused element. It misses real key presses and what a screen reader says.
- The live drive in a browser: catches Tab, Enter, Space, and the focus in a real page. It misses what a screen reader says.
- The documents test: catches a route table row without the retry.

## Risks

- Riskiest: item 2, because the end of the retry and the new result must reach the screen in one render, or a new alert announces the old text first
- What supports it: `useBaseQuery.js:41` of the installed React Query 5.108.9 reads the query's current result on every render. No probe ran, so the test `never shows the old error text in the new alert` settles it
- `query.js:355` of the installed query-core cancels a running fetch only when `cancelRefetch` is set, so a press with `false` joins it. The test `joins the request the page sent by itself` settles it
- Item 3 rests on React running a removed component's layout effect cleanup while its button is still in the document. The focus tests settle it
- A status that holds a button may be read aloud when it first appears, and again when "Trying…" turns back into "Try again". A screen reader may then say "Try again" beside the error text after each failure. Accepted, since it names what the person can do
- After a retry finds no dish, the focus is on the missing-dish text. On the tab's return the page asks again by itself, and a dish or a failure then removes that text, and the focus with it. Accepted, since AC8 covers the button alone
- A failure that a retry cannot fix, such as a missing API address, shows the button too, as the requirement accepts
- Risk `low`: one page changes, nothing but its test imports it, and a revert undoes it

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Related

- [The requirement](requirement.md)
- [dish-page-title plan](../2026-12-25-dish-page-title/plan.md)
