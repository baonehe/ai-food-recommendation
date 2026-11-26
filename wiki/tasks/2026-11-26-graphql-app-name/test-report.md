# Test report for graphql-app-name

> [!SUCCESS] Pass
> Created `2026-11-26` · Updated `2026-11-26` · Command `docker compose exec -T backend uv run pytest tests/test_app_info.py; docker compose exec -T frontend npm test -- src/app/page.test.tsx` · Tests run `32` · Scope `scoped`

<!-- Status: Pass · Fail · Not applicable when no test command is recorded or
     the recorded command is None. Set it from the run, not from expectation,
     with `task-step.sh --set . <task> test <status>`. The gates read steps.yml. Set Updated on every re-run.
     Tests run: how many tests the command ran, read from its own output.
     Scope: `full` when the run was the whole suite, `scoped` when it ran only the
     tests of the changed files. The test step of /baozi-build sets it. The kinds
     refactor, fix, perf, and visual-parity always run `full`.
     test-gate.sh refuses to ship a report that is not Pass or that ran 0
     tests, unless the user waived tests for this task. To record that, add a
     line here that starts with "Waived:" and gives the user's reason. The
     handover step of /baozi-build copies it into the PR text. -->

## Result
<!-- Pass/fail counts. -->

32 passed, 0 failed: 14 in `tests/test_app_info.py` and 18 in `src/app/page.test.tsx`.

`baozi test-command --scoped` printed a command that runs `tests/test_health.py::test_health_returns_ok` and one `-t` filtered frontend test, with `apps/...` paths the containers do not have. This run uses the two changed test files instead, one command each.

## Cases
<!-- One line per acceptance criterion in requirement.md, in its order, with
     the test that checks it and what this run showed:
     - [x] <criterion>: `<test name>` passed
     - [ ] <criterion>: `<test name>` failed
     - [ ] <criterion>: no test
     A drive under Live check counts as a test, named as `<feature> <case>`.
     The steps live in the feature's Driving it section, not here. -->

- [x] `{ appInfo { appName } }` returns the app name: `test_app_info_returns_the_app_name` passed
- [x] `{ appInfo { appName dbSchemaVersion } }` returns both fields: `test_app_info_returns_the_app_name_with_the_schema_version` passed
- [x] With the database stopped, `{ appInfo { appName } }` returns `data` null and `DATABASE_UNAVAILABLE`: `test_app_name_query_reports_database_unavailable_when_the_database_is_down` passed
- [x] The home page shows `App name: ...` above `Schema version: ...` as two `<p>` elements: `shows the app name above the schema version as two paragraphs` passed
- [x] The query in `app-info.graphql`, in `page.tsx`, and in `graphql.ts` include `appName`: `sends the AppInfo document that codegen typed` passed for the first two. `graphql.ts` is checked by `tsc --noEmit` through the `satisfies { data: AppInfoQuery }` fixture, not by a test.
- [x] A response with `appInfo` but no `appName`, or `appName` but no `dbSchemaVersion`, shows the generic error with `role="alert"`: `shows a generic message and no app info when appInfo lacks appName` and `... lacks dbSchemaVersion` passed
- [x] The loading text and the database-unavailable message are unchanged: `announces Loading… as a status while the request is pending` and `shows a message written from the error code and no raw error text` passed
- [x] The full suite passes: `baozi full-check` printed `full suite: pass`, `lint: pass`, and `build: pass` before the handover.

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

## Browser check
<!-- First line `Reached: browser`, `Reached: screenshot`, or
     `Reached: code only`, then one line per page: what was checked and what
     it showed. The live step of /baozi-build says when and how to fill it. Empty otherwise. -->

Reached: screenshot

- `/` with a healthy stack: `browser-use` on its own headless Chrome showed the page text `App name: AI Food Recommendation` and `Schema version: 1`, and the paragraph list `["App name: AI Food Recommendation", "Schema version: 1"]`. Screenshot: `live/app-name-ok.png`.
- `/` with the database stopped: one `<p role="alert">` with `The database is unavailable. Try again in a moment.`, and no `App name:` or `Schema version:` text. Screenshot: `live/app-name-db-down.png`.
- The `mcp__chrome-devtools__*` tools were not used, so the mode is `screenshot`, not `browser`.
- API drives with `curl` against `http://localhost:18000/graphql` all passed: `{ appInfo { appName } }` returned `{"data":{"appInfo":{"appName":"AI Food Recommendation"}}}`, `{ appInfo { appName dbSchemaVersion } }` returned both fields, and with the database stopped `{ appInfo { appName } }` returned `data` null and `DATABASE_UNAVAILABLE`. Their rows are in `live-check.tsv`. The rendered list above shows only the newest row for each case.
- A first web drive failed because the dev stack's `next dev` held `apps/frontend/.next/dev/lock` and the isolated frontend could not start. The dev stack was stopped and the two web drives ran again and passed. The old fail rows stay in `live-check.tsv`.
- The page text in `wiki/features/schema-version-page.md:23` still expects only `Schema version: 1`. The requirement keeps `wiki/features/` out of scope, so `/baozi-verify-features` updates it later.

## Live check
<!-- One line per feature and case, which live-check.sh render writes
     between the two markers below. Type nothing here. test-gate.sh refuses
     a listed feature that lacks a passing success row or a passing failure
     row. The live step of /baozi-build says how to record a drive, and
     live-check.sh render also lists a failing drive under Failures. Empty otherwise. -->
<!-- live:begin -->
- `schema-version-page` success: pass, exit - against -, evidence `wiki/tasks/2026-11-26-graphql-app-name/live/app-name-ok.txt`, commit `29e2533`
- `schema-version-page` failure: pass, exit - against -, evidence `wiki/tasks/2026-11-26-graphql-app-name/live/app-name-db-down.txt`, commit `29e2533`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
