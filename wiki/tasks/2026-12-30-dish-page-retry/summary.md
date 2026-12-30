# Summary of dish-page-retry

> [!NOTE] Draft
> Created `2026-12-30` · Updated `2026-12-30` · Kind `feature` · Risk `low`

<!-- `baozi task-advance` writes the status line from state.yml, Merged once the
     PR is merged, which closes the task. Set Updated whenever this file
     changes. -->

## What changed

A failed load on the dish page now shows a "Try again" button that asks for the dish again with React Query's `refetch({ cancelRefetch: false })`, which joins a request that already runs. The page keeps a small retry state, `{ running, finished }`, because `isFetching` cannot tell a press from a request the page sends by itself. `finished` is the `key` of the alert, so each failed retry mounts a new alert.

Read closely two parts of `apps/frontend/src/app/dishes/[id]/page.tsx`: `key={id}` on `Dish`, which stops a retry of one dish from leaking into the next, and `RetryButton` with `takeLostFocus`, which move the keyboard focus to the result when the button disappears.

Correct hypothesis: 1 · Evidence: with the reply 5 ms slower the test failed 10 of 10 runs, and with `findByRole` it passed 10 of 10 with the same slow reply. With the normal reply, the whole file passed 30 of 30 runs. Hypothesis 3 is false, since the test also failed when it ran alone.

This line is about a new test that checked the page before the result was rendered. The fix changed the test and not the page.

## Why

When the page of a dish failed to load, it said "Try again in a moment." and offered no way to do so, so the person had to reload the whole page.

## Acceptance criteria

- [x] AC1: When the page shows "The database is unavailable. Try again in a moment." or "Something went wrong. Try again in a moment.", it also shows a button that reads "Try again" · Evidence: `shows an alert and no dish when the request fails with %s` and `shows an alert and no dish when the reply holds %s` in `page.test.tsx`, and `live/dish-page-retry-failure-1.log`
- [x] AC2: The page shows no such button while it shows the dish, "This dish does not exist.", or "Loading…" · Evidence: `shows no Try again button while the page shows %s`, and both logs in `live/`
- [x] AC3: Pressing the button asks for the same dish again without reloading the page. Until the answer comes, the error text stays on screen and the button reads "Trying…", announced to a screen reader as a status · Evidence: `keeps the error text and announces Trying… while a retry runs`, and `live/dish-page-retry-failure-1.log`. They check the `status` role, see **Open items**
- [x] AC4: When the new attempt succeeds, the page shows the dish's name and spice level, no error text, and the tab title "<name> · baozi-food", as after a normal load · Evidence: `shows the dish and its title when a retry succeeds`, and `live/dish-page-retry-success-1.log`
- [x] AC5: When the new attempt fails, the page shows the error text of the new failure, and the button reads "Try again" and can be pressed again, with no limit on the number of attempts. The text is announced as a new alert, also when it is the same text as before · Evidence: `announces each failed retry as a new alert and can be pressed again`, `never shows the old error text in the new alert`, and `live/dish-page-retry-failure-1.log`. They check that the `alert` element is new, see **Open items**
- [x] AC6: When the new attempt finds no such dish, the page shows "This dish does not exist." and no button · Evidence: `shows the missing-dish text and no button when a retry finds no dish`, and `live/dish-page-retry-failure-1.log`
- [x] AC7: Pressing the button while a request for the dish is already running, also one the page sent by itself, sends no further request. The button reads "Trying…" until that request ends · Evidence: `sends one request for two presses`, `joins the request the page sent by itself`, and `live/dish-page-retry-failure-1.log`
- [x] AC8: The button works with Tab, Enter, and Space, and keeps the keyboard focus while it reads "Trying…". When the button disappears while it holds the focus, the focus moves to the dish's name or to "This dish does not exist.". In every other case the page leaves the focus where it is · Evidence: real key events in both logs in `live/`, `keeps the focus on the button during and after a failed retry`, `moves the focus from the button to %s`, and `leaves a focus outside the button where it is`
- [x] AC9: The line on the dish page in `docs/technical-design.md` says a failed load can be tried again on the page · Evidence: `test_the_documents_hold_the_dish_page` in `tests/test_ci_workflow.py`

## Tests

- full suite: pass (`docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test`), 406 tests: 304 backend, 102 frontend
- `python3 tests/test_ci_workflow.py`: 26 pass, 0 fail
- lint: pass (`ruff check`, `ruff format --check`, `mypy app`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`)
- typecheck: not recorded
- build: pass (`docker compose exec -T frontend npm run build`)
- The full check ran at 2026-12-30T03:55:50Z, and the code is unchanged since
- Review: 1 round, no finding
- Not tested: what a screen reader speaks, a browser against a production build, and the deployed site

## Evidence

Live check, in headless Chrome against `next dev`, with real key events and the dish requests refused or answered inside the browser:

- `dish-page-retry` failure: pass, `wiki/tasks/2026-12-30-dish-page-retry/live/dish-page-retry-failure-1.log`
- `dish-page-retry` success: pass, `wiki/tasks/2026-12-30-dish-page-retry/live/dish-page-retry-success-1.log`
- Screenshots: `wiki/tasks/2026-12-30-dish-page-retry/live/failed.png` at 1280 px, and `wiki/tasks/2026-12-30-dish-page-retry/live/trying.png` at 375 px

## Merge danger

None: only `page.test.tsx` imports the page, and the shared `error-messages.ts` and `graphql-client.ts` are not in the file list. The live drives under `wiki/tasks/` are records of earlier tasks, and no check runs them.

## Handover checklist

- [x] Acceptance criteria: AC1 to AC9 are met, each with its evidence above
- [x] Lint, type check, tests, build: all pass in the full check
- [x] Architecture, design system, API contract: `/baozi-review` has no open finding. At this tier it ran the `code-review` source alone
- [x] Tests for new behavior: 22 more tests on the dish page, and one more assertion on the documents
- [x] Secrets: the diff holds no `.env` file and no key
- [x] Documentation: `docs/technical-design.md` is updated

## How to check

- Low risk: read **What changed** and **Evidence**.

## Decisions made without asking

- The heading and the missing-dish text take the focus through a ref callback, which React runs in the same commit that removes the button. The plan named a second layout effect. Both focus the element before the browser paints, and the callback needs no ref for each element type. To undo, read the ref in a `useLayoutEffect` of `Content`.
- The ref that records a lost focus is in `Content`, which stays mounted from one state to the next, so the component that holds the query passes one prop less. To undo, move it to `Dish`.
- `page.test.tsx` gained the helpers `pageOf` and `returnToTab`. `renderPage` and the earlier test of the tab's return now use them, so the same lines are not written twice. To undo, write the lines back into both.
- The tests press the button with the mouse event of `fireEvent.click`, as the plan says. Real keys are left to the live step.

## Wiki updates

Deferred to `/baozi-wiki`, 1 patch:

- New page `wiki/decisions/2026-12-30-word-a-retry-as-try-again.md`, status accepted: "A button that lets a person try a failed load again reads 'Try again', the words the error text already uses. While the attempt runs it reads 'Trying…', and the error text stays on screen, so the person still knows why they have to try again." Rejected: the word "Retry", which the client chose first and then replaced, and "Loading…" in place of the error text. Source: DEC-1 and DEC-3 of this task. M6 plans automatic retries and new screens, and would not know this choice without the page.

## Rollback

Two-way. Revert the commit. No data, schema, or public contract changes.

## Deployment

None.

## After merge

None.

## Open items

- Danger: a screen reader may say "Try again" beside the error text after each failed retry, because the status holds the button. The plan accepted this
- Danger: after a retry finds no dish, the focus is on the missing-dish text. If the page's own request on the tab's return then gives another result, that text and the focus go away. The plan accepted this
- Test Result: nobody ran a screen reader, so what it says for "Trying…" and for each new alert is not verified
- Test Result: no automated accessibility check ran, since `wiki/CONVENTIONS.md` records none
- Test Result: the browser drive ran on `next dev` alone. The production build passes, but nobody opened it in a browser
- Test Result: the Next.js development tools show a "1 Insight" badge in both screenshots. Nobody opened it, so it is unknown what it reports and whether the page showed it before this change

## Cost

Sessions 1 · Turns 4 · Active time 22m

| Model | Input | Cache write | Cache read | Output |
| --- | ---: | ---: | ---: | ---: |
| `claude-opus-5-6` | 124 | 169,099 | 12,150,303 | 53,307 |
| `claude-opus-5-6`, subagents | 44 | 228,724 | 883,381 | 39,928 |
| Total | 168 | 397,823 | 13,033,684 | 93,235 |

## Related

- [The requirement](requirement.md)
- [The plan](plan.md)
- [The test report](test-report.md)
