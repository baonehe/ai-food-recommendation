# Test report for dish-page-title

> [!SUCCESS] Pass
> Created `2026-12-25` · Updated `2026-12-25` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `384` · Scope `full`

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

384 passed, 0 failed: 304 backend and 80 frontend. `python3 tests/test_ci_workflow.py` also ran apart from this count: 9 passed, 0 failed.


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

- [x] AC1: For an existing dish, once the page shows its name, the tab title reads "<name> · baozi-food", such as "Phở bò · baozi-food" · `titles the tab with the dish's name and the product's name`, `titles the tab at once for a dish already in the cache`, `titles the tab with a dish name that holds HTML as text` passed
- [x] AC2: While the page shows "Loading…", an error text, or the text for a dish that does not exist, the tab title reads "baozi-food". The title follows what the page shows, so it also reads "baozi-food" while the page asks again after a failure, and never holds the name of a dish opened earlier in the same tab · `keeps the title baozi-food while the page shows no dish` (5 cases), `keeps the title baozi-food while it asks again after a failure`, `drops the name of the dish shown before while another dish loads` passed
- [x] AC3: Two tabs open on two dishes with different names show two different titles, each starting with its own dish's name · `gives two dishes two titles that start with their own names` passed
- [x] AC4: The home page's tab title reads "baozi-food", also once it is shown after a person follows "Back to home" from a dish's page · `gives the title back when the page is left` passed. The home page itself is checked only by the browser drive `dish page, Back to home`
- [x] AC5: The route table of `docs/technical-design.md` says the dish page titles the tab with the dish's name · `test_the_documents_hold_the_dish_page` passed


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

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. The live step of /baozi-build says how to record a drive, and
     live-check.sh render also lists a failing drive under Failures. Empty otherwise. -->
<!-- live:begin -->
- Not verified: no verify- skill in .claude/skills for the screen; the browser drives of the implement step are in wiki/tasks/2026-12-25-dish-page-title/live/dev.log and live/production.log, outside this live check
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
