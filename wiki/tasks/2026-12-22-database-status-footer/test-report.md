# Test report for database-status-footer

> [!SUCCESS] Pass
> Created `2026-12-22` · Updated `2026-12-22` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `191` · Scope `full`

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
191 passed, 0 failed: 152 backend (pytest), 39 frontend (vitest).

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

- [x] AC6: every page and the 404 page shows the loading text and then the working text · `apps/frontend/src/app/layout.test.tsx::renders the page and then the database status footer` and `apps/frontend/src/app/database-status-footer.test.tsx::shows checking and then the database as working` passed
- [x] AC7: a stopped database shows the disconnected text · `apps/frontend/src/app/database-status-footer.test.tsx::shows the database as disconnected when databaseReachable is false` passed
- [x] AC8: a stopped, slow, or failing backend shows the unreachable text and leaves the page working · `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable after one attempt` (6 cases), `apps/frontend/src/app/database-status-footer.test.tsx::shows the server as unreachable and sends nothing when the API URL is unset`, and `apps/frontend/src/app/layout.test.tsx::keeps the page working when the status check fails` passed
- [x] AC9: the footer follows the database within 70 seconds · `apps/frontend/src/app/database-status-footer.test.tsx::starts a check 60 seconds after the previous one started when checks take 8 seconds` and `apps/frontend/src/app/database-status-footer.test.tsx::keeps the last status during a check and then follows the database down and up again` passed
- [x] AC11: a return to a hidden tab checks at once · `apps/frontend/src/app/database-status-footer.test.tsx::checks at once on return to a tab hidden for more than 60 seconds` (2 cases), `apps/frontend/src/app/database-status-footer.test.tsx::checks again 1 second after a check that was held longer than 60 seconds`, and `apps/frontend/src/app/database-status-footer.test.tsx::waits for the cycle on return to a tab hidden for less than 60 seconds` passed
- [x] AC12: a screen reader hears a changed status only · `apps/frontend/src/app/database-status-footer.test.tsx::announces a changed status politely in Vietnamese` and `apps/frontend/src/app/database-status-footer.test.tsx::changes nothing in the live region when the status stays the same` passed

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
- Not verified: the screen was not driven: the project has no verify- skill, so the footer in a real browser, the keyboard pass, the accessibility check, the hidden-tab return and the stopped database or backend cases are unverified
- `databaseReachable` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/databaseReachable-success-1.log`, commit `561bdfb`
- `cors` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/cors-success-1.log`, commit `561bdfb`
- `databaseReachable` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/databaseReachable-failure-1.log`, commit `561bdfb`
- `footer-ssr-home` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/footer-ssr-home-success-1.log`, commit `561bdfb`
- `footer-ssr-unknown-url` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-database-status-footer/live/footer-ssr-unknown-url-success-1.log`, commit `561bdfb`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
