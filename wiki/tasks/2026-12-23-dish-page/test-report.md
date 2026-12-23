# Test report for dish-page

> [!SUCCESS] Pass
> Created `2026-12-23` · Updated `2026-12-23` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `355` · Scope `full`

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

| Command | Passed | Failed |
| --- | --- | --- |
| `docker compose exec -T backend uv run pytest` | 295 | 0 |
| `docker compose exec -T frontend npm test` | 60 | 0 |
| `python3 tests/test_ci_workflow.py` | 9 | 0 |

The third command ran apart from the full suite, which does not include it. `Tests run` counts the first two.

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

- [x] AC1: the page shows the name and the spice level in words · `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the name and the spice level in words for level %i` passed for levels 0 to 3
- [x] AC2: the page announces "Loading…" as a status · `apps/frontend/src/app/dishes/[id]/page.test.tsx::announces Loading… as a status while the request is pending` passed
- [x] AC3: each failure shows its text as an alert and no dish · `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows an alert and no dish when the request fails with %s` and `::shows an alert and no dish when the reply holds %s` passed
- [x] AC4: a valid id that no dish has shows the text of Q1 · `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the missing-dish text when no dish has the id` passed
- [x] AC5: an id the API refuses shows the text of AC4, and no answer shows the text of AC3 · `apps/frontend/src/app/dishes/[id]/page.test.tsx::shows the missing-dish text when the API refuses the id` and `::shows the generic text when no answer comes back for an invalid id` passed
- [x] AC6: the home page keeps its texts · `apps/frontend/src/lib/error-messages.test.ts::returns the exact text for %s` and the unchanged `apps/frontend/src/app/page.test.tsx` passed
- [x] AC7: the documents hold the page · `tests/test_ci_workflow.py::DishPageDocsTest.test_the_documents_hold_the_dish_page` passed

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

Reached: browser, headless google-chrome driven over the DevTools protocol by `live/drive.mjs`. The developer ran the script on 2026-12-23. An agent that did not write the code judged its logs and 7 of its screenshots, and opened no browser.

- Second live round, at the commit `ff4aeca`: it called the API again and fetched the served HTML of `/dishes/990099`, which holds "Loading…" in a `role=status` element.
- The second round opened no browser, because the project owner asked that `live/drive.mjs` not run again. Every other line of this section comes from the first round.
- `page.tsx` has a newer modification time than the first round. Its content is the same as in the tree `fb2f4cc` that the review read, as is the rest of `apps/`, `docs/`, and `tests/`.
- Value: the levels 0 to 3 each show the name and the right "Spice level:" line. A name that holds an `<img onerror>` tag shows as plain text.
- Loading: a held request shows "Loading…" in one `role=status` element, and the dish replaces it after release.
- Missing or invalid id: `990099`, `abc`, `0`, `05`, and `9223372036854775808` each show "This dish does not exist." in one `role=alert` element.
- No network: `990099` and `abc` show "Something went wrong. Try again in a moment." in one `role=alert` element.
- Database stopped: `990099` shows "The database is unavailable. Try again in a moment." in one `role=alert` element. The database ran again afterwards.
- No state scrolls sideways at 375 or 1280 pixels.
- Keyboard: not applicable, because the page adds no interactive control.
- Outside the change: the development badge of Next.js shows "1 Insight" in every screenshot viewed. Its cause is unknown.
- Not verified: AC2, "Loading…" announced as a status, which needs assistive technology to confirm
- Not verified: AC3, both error texts announced as an alert, which needs assistive technology to confirm
- Not verified: AC4, the missing-dish text announced as an alert, which needs assistive technology to confirm
- Not verified: AC5, the same text announced as an alert for an invalid id, which needs assistive technology to confirm
- Not verified: automated accessibility check, none recorded in wiki/CONVENTIONS.md
- Not verified: the browser console of the page, which `live/drive.mjs` does not read
- Not verified: AC3 in the browser for a reply with no dish, a level outside 0 to 3, or a timeout, which `live/drive.mjs` does not produce

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. The live step of /baozi-build says how to record a drive, and
     live-check.sh render also lists a failing drive under Failures. Empty otherwise. -->
<!-- live:begin -->
- `dish-page` success: pass, exit - against -, evidence `wiki/tasks/2026-12-23-dish-page/live/levels.log`, commit `3981996`
- `dish-page-loading` success: pass, exit - against -, evidence `wiki/tasks/2026-12-23-dish-page/live/loading.log`, commit `3981996`
- `dish-page-missing` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-23-dish-page/live/missing.log`, commit `3981996`
- `dish-page-network` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-23-dish-page/live/network.log`, commit `3981996`
- `dish-page-database` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-23-dish-page/live/database.log`, commit `3981996`
- `graphql-dish-not-found` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-dish-page/live/graphql-dish-not-found-failure-3.log`, commit `ff4aeca`
- `graphql-dish-bad-request` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-dish-page/live/graphql-dish-bad-request-failure-3.log`, commit `ff4aeca`
- `dish-page-served` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-23-dish-page/live/dish-page-served-success-1.log`, commit `ff4aeca`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
