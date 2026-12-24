# Test report for dish-back-home-link

> [!SUCCESS] Pass
> Created `2026-12-24` · Updated `2026-12-24` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `363` · Scope `full`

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

363 passed, 0 failed, run again at the handover on the code after the last fix round. Pytest ran 295 backend tests and Vitest ran 68 frontend tests, 26 of them in the dish page's test file. The two halves of the command ran as separate commands.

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

- [x] AC1: one "Back to home" link to `/` before the dish · `page.test.tsx::shows one Back to home link to the home page beside the dish` passed
- [x] AC2: following the link opens the home page at `/` · `back-home-link-click success` passed, with `back-home-link-keyboard-enter success`
- [x] AC3: the same link before the status "Loading…" · `page.test.tsx::shows the Back to home link outside the status while the request is pending` passed
- [x] AC4: the same link, then the alert text alone, for a missing dish and every failure · the five `page.test.tsx` cases the plan's Proof names passed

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

Reached: browser. The developer ran `live/drive.mjs` in headless google-chrome with a temporary profile, against the local `next dev` stack. An agent that did not write the code judged the logs and all 11 screenshots, and did not drive.

- Existing dish, 375 and 1280 px: one "Back to home" link to `/` stands above "Bún bò Huế" and "Spice level: medium". A mouse click opened `/`, which showed "Schema version: 1". The log alone proves that page, with no screenshot.
- Loading, 375 and 1280 px: with the dish request held, the link stands before and outside a status that reads "Loading…". The link stays when the dish arrives.
- Missing dish and invalid id, 375 and 1280 px: the link, then the alert "This dish does not exist.", with no name or spice level. A click from `/dishes/abc` opened `/`.
- Dish request refused, 375 and 1280 px: the link, then the alert "Something went wrong. Try again in a moment.", with no raw error text. Only the dish request was refused, so this is not a fully offline browser.
- Layout: no sideways scroll at either width in these states.
- Keyboard, existing dish only: the first Tab reaches the link with a visible outline, a second Tab leaves it, and Enter opens `/`. The second Tab landed on the Next.js development overlay, which a production build does not have.
- Not verified: the browser console, which `live/drive.mjs` does not read, so a new console error would not show
- Not verified: the new request when a visitor returns to a dish page after a failure, in a browser. Only `page.test.tsx` covers it
- Not verified: the alert staying while the page asks again when the tab comes back into view, in a browser. Only `page.test.tsx` covers it
- Not verified: AC4 in a browser for a stopped database, a timeout, a null dish, and an unknown spice level, which `live/drive.mjs` does not produce
- Not verified: C5, how the status and the alert are announced, which needs assistive technology to confirm
- Not verified: automated accessibility check, none recorded in wiki/CONVENTIONS.md
- Not verified: keyboard use in the loading and alert states, and a production build, which the drive does not cover
- Outside the change: the development badge of Next.js shows "1 Insight" in all 11 screenshots, as it did in the `dish-page` task. Its cause is unknown.

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. The live step of /baozi-build says how to record a drive, and
     live-check.sh render also lists a failing drive under Failures. Empty otherwise. -->
<!-- live:begin -->
- `back-home-link-click` success: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/click.log`, commit `bf13ec7`
- `back-home-link-keyboard` success: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/keyboard.log`, commit `bf13ec7`
- `back-home-link-keyboard-enter` success: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/keyboard.log`, commit `bf13ec7`
- `back-home-link-keyboard-leave` success: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/keyboard.log`, commit `bf13ec7`
- `back-home-link-loading` success: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/loading.log`, commit `bf13ec7`
- `back-home-link-missing` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/missing.log`, commit `bf13ec7`
- `back-home-link-invalid-id` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/missing.log`, commit `bf13ec7`
- `back-home-link-network` failure: pass, exit - against -, evidence `wiki/tasks/2026-12-24-dish-back-home-link/live/network.log`, commit `bf13ec7`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
