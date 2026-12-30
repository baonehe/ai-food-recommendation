# Test report for dish-page-retry

> [!SUCCESS] Pass
> Created `2026-12-30` · Updated `2026-12-30` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `406` · Scope `full`

<!-- `baozi task-advance` writes the status line from state.yml, Pass once the
     run passes. Run it, then record `test passed` or `failed` from the run, not
     from expectation. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     Scope: `full` when the run was the whole suite, `scoped` when it ran only the
     tests of the changed files. The test step of /baozi-build sets it. The kinds
     refactor, fix, perf, visual-parity, upgrade, and migration always run `full`.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. The
     handover step of /baozi-build copies it into the PR text. -->

## Result
<!-- Pass/fail counts. -->

406 passed, 0 failed: 304 in the backend and 102 in the frontend. The documents test, `python3 tests/test_ci_workflow.py`, ran on its own: 26 passed, 0 failed.

An earlier run on the same page code had 1 failure, a flaky new test. **Debug** and **Discoveries** in [progress.md](progress.md) hold its cause and its fix.

## Cases
<!-- One line per acceptance criterion in requirement.md, in its order, led
     by its id, with the test plan.md's Proof names for it and what this run
     showed:
     - [x] AC1: <criterion> · `<test name>` passed
     - [ ] AC2: <criterion> · `<test name>` failed
     - [ ] AC3: <criterion> · no test
     A drive under Live check counts as a test, named as `<feature> <case>`.
     The steps live in the feature's Driving it section, not here.
     test-gate.sh refuses an id of requirement.md with no line. A requirement
     whose criteria have no ids is checked by the number of lines instead. -->

Every test below without a path is in `apps/frontend/src/app/dishes/[id]/page.test.tsx`.

- [x] AC1: both error texts come with one "Try again" button · `shows an alert and no dish when the request fails with %s` and `shows an alert and no dish when the reply holds %s` passed
- [x] AC2: no button with the dish, the missing-dish text, or "Loading…" · `shows no Try again button while the page shows %s` passed
- [x] AC3: a press asks for the same dish, keeps the error text, and shows "Trying…" as a status · `keeps the error text and announces Trying… while a retry runs` passed
- [x] AC4: a retry that succeeds shows the dish and its tab title · `shows the dish and its title when a retry succeeds` passed
- [x] AC5: a retry that fails shows the new failure as a new alert, and the button works again · `announces each failed retry as a new alert and can be pressed again` and `never shows the old error text in the new alert` passed
- [x] AC6: a retry that finds no dish shows the missing-dish text and no button · `shows the missing-dish text and no button when a retry finds no dish` passed
- [x] AC7: a press during a running request sends none · `sends one request for two presses` and `joins the request the page sent by itself` passed
- [x] AC8: the focus stays on the button or moves to the result · `keeps the focus on the button during and after a failed retry`, `moves the focus from the button to %s`, and `leaves a focus outside the button where it is` passed. Tab, Enter, and Space are pressed in the browser by `dish-page-retry failure` and `dish-page-retry success`, which passed
- [x] AC9: the route table names the retry · `tests/test_ci_workflow.py::DishPageDocsTest::test_the_documents_hold_the_dish_page` passed

## Failures
<!-- One per failing test: name and error. Empty if none. -->

## Baseline
<!-- Only when plan.md's Kind is refactor: the same command run on the base
     ref before any change, as one line `Tests run <n>`. test-gate.sh refuses
     a refactor that runs fewer tests than this. Empty otherwise. -->

## Replaced tests
<!-- Refactor only when the run count falls below Baseline. Copy the approved
     entries from plan.md as evidence of what the run replaced, one per line:
     - path/old.test.ts::case -> path/new.test.ts::case -->

## Base run
<!-- Only when plan.md's Kind is fix: the tests this task added or changed,
     run with the same command on the base commit, as one line `Failed <n>`.
     test-gate.sh refuses a fix whose base run failed nothing, because then
     the new test never caught the bug. Empty otherwise. -->

## Measurement
<!-- Only when plan.md's Kind is perf: the command from plan.md's
     Measurement, run on the base commit and on the branch, as two lines:
     Before `<number>` from `<command>`
     After `<number>` from `<command>`
     test-gate.sh refuses a perf report missing either number, or whose two
     numbers came from different commands. Empty otherwise. -->

## Visual diff
<!-- Only when plan.md's Kind is visual-parity: one line per screen from
     plan.md's Screens, comparing its capture on the base commit with the
     branch, as
     - `<screen>` at <size>: `<n>` differing pixels
     test-gate.sh refuses a report with no line, or with any screen above 0.
     Empty otherwise. -->

## Design diff
<!-- Only when plan.md's Kind is design-parity: one line per screen of
     plan.md's Design, comparing its capture on the branch with its design, as
     - `<screen>` at <size>: matches, capture `design/<file>.png`
     - `<screen>` at <size>: differs, accepted: <what, and the user's reason>, capture `design/<file>.png`
     - `<screen>` at <size>: differs: <what>, capture `design/<file>.png`
     The capture sits in the task folder. test-gate.sh refuses a screen of the
     plan with no line, a line that differs without the user's acceptance, and
     a capture that is not in the task folder. Empty otherwise. -->

## Signals seen
<!-- Only when plan.md's Kind is observability: one line per signal of
     plan.md's Signals, with how this run saw it emitted, as
     - <Log, Metric, Health, or Alert> `<name>`: seen, <the test or the command that showed it>
     test-gate.sh refuses a signal of the plan with no line, and a line that
     does not say seen. Empty otherwise. -->

## Migration
<!-- Only when plan.md's Kind is migration: one line per migration, backfill,
     and down migration run on a database at the base commit's schema with rows
     in it, in the order they ran, as
     - `<command>`: exit `<n>`, rows `<before>` → `<after>`
     test-gate.sh refuses a report with no line, or with a run whose exit is
     not 0. Empty otherwise. -->

## Browser check
<!-- First line `Reached: browser`, `Reached: screenshot`, or
     `Reached: code only`, then one line per page: what was checked and what
     it showed. The live step of /baozi-build says when and how to fill it. Empty otherwise. -->

Reached: browser, headless google-chrome over the DevTools protocol through `live/drive.mjs`, against `next dev`

- `/dishes/990010` at 1280 px, `live/failed.png`: the error text, the button "Try again" with a visible focus outline, and the footer
- `/dishes/990010` at 375 px, `live/trying.png`: the same error text and the button "Trying…" with a visible focus outline
- Real key events: Tab reaches the button, Enter and Space start a retry, Tab leaves it, and Shift+Tab returns. The browser refused or answered the dish requests itself, so the real API gave no dish answer in this drive
- Not verified: what a screen reader says for the status of AC3 and the new alert of AC5, which needs assistive technology to confirm
- Not verified: automated accessibility check, none recorded in wiki/CONVENTIONS.md
- Not verified: the "1 Insight" badge of the Next.js development tools, visible in both screenshots. Nobody opened it, so it is unknown what it reports and whether the page showed it before this change

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. The live step of /baozi-build says how to record a drive, and
     live-check.sh render also lists a failing drive under Failures. Empty otherwise. -->
<!-- live:begin -->
- `dish-page-retry` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-30-dish-page-retry/live/dish-page-retry-failure-1.log`, commit `0634ab8`
- `dish-page-retry` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-30-dish-page-retry/live/dish-page-retry-success-1.log`, commit `0634ab8`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
