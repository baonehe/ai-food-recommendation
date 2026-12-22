# Test report for dish-spice-level

> [!SUCCESS] Pass
> Created `2026-12-23` · Updated `2026-12-23` · Command `docker compose exec -T backend uv run pytest && docker compose exec -T frontend npm test` · Tests run `272` · Scope `full`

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

272 passed, 0 failed: 233 backend (Pytest) and 39 frontend (Vitest). The run is on the code after the merge of `dev` and the fix of review round 4.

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

- [x] AC1: After the migration runs on a database holding visible and hidden dishes, "Mì cay", "MÌ CAY", "Lẩu (cay)", "Gà xào ớt" in both Unicode forms, and "Mì không cay" have level 2, "Trái cây" and "Phở bò" have level 0, and the other columns of every dish are unchanged · `test_stored_dishes_get_the_level_of_the_matching_rule` passed
- [x] AC2: The migration succeeds on a database with no dish · `test_an_empty_database_upgrades` passed
- [x] AC3: When the migration fails, the Alembic revision, the columns of `dishes`, and its rows are the same as before it ran, and the new backend version does not start · `test_a_failed_migration_changes_nothing`, `test_an_unreachable_database_fails_the_migration`, `test_the_backend_starts_only_after_the_migration_succeeds` passed
- [x] AC4: When two processes run the migration at once, every dish ends with the level the matching rule of UC3 gives it · `test_two_migrations_at_once_fill_the_levels_once` passed
- [x] AC5: The database rejects a direct write of -1, 4, or null as a dish's spice level, and an insert that leaves the level out, as an older import command sends · `test_the_database_rejects_an_invalid_or_missing_level` passed
- [x] AC6: After an import of a file with the levels 0, 1, 2, and 3, `dish` returns the level in the file for each dish. After a second import with other levels, it returns the new ones · `test_dish_returns_the_level_of_the_latest_import` passed
- [x] AC7: When five rows hold an empty cell, the text "cay", 1.5, -1, and 4 under `do_cay`, the import prints one line per row with its number, the column name, and the reason, and the database is unchanged · `test_each_invalid_spice_level_is_printed_and_nothing_is_written` passed
- [x] AC8: A file without the `do_cay` column prints a line that contains `missing columns: do_cay`, and the database is unchanged · `test_a_file_without_the_spice_level_column_is_refused` passed
- [x] AC9: With the database down or the password wrong, the import exits with a non-zero code and writes nothing · `test_an_import_without_a_usable_database_fails` passed
- [x] AC10: When two imports of the same dishes with different levels run at once, each import that exits with 0 has written its whole file, each other one has written nothing, and every dish holds the level of the import that committed last · `test_two_imports_at_once_each_write_all_or_nothing`, `test_an_import_blocked_by_a_lock_writes_nothing` passed
- [x] AC11: `dish` returns a hidden dish with its level · `test_dish_returns_a_hidden_dish` passed
- [x] AC12: `dish` returns the same result with no token and with a wrong token, for as long as M3 has not shipped · `test_dish_ignores_the_token` passed
- [x] AC13: `dish` returns `BAD_REQUEST` for the ids "abc", "0", "05", "-1", and "9223372036854775808", and `NOT_FOUND` for a valid id that no dish has · `test_dish_rejects_an_invalid_id_before_reading_the_database`, `test_dish_reports_not_found` passed
- [x] AC14: With the database stopped, `dish` returns `DATABASE_UNAVAILABLE` · `test_dish_reports_database_unavailable` passed
- [x] AC15: `dish` queries sent while an import changes the level return only the old or the new level, with no `errors` · `test_dish_returns_the_old_or_the_new_level_during_an_import` passed
- [x] AC16: `docs/PRD.md` lists `do_cay` in the import template. It and `PRODUCT.md` say that the MVP stores and returns the spice level but does not use it in the profile, the search, or the agent. The technical design holds the new column, the new field, and its exception to the token rule. `docs/architecture/README.md` names the same exception, and M3 in the roadmap says that it puts the field behind a token · no test: the added sentences were read in the diff of the pages, and match
- [x] AC17: `docs/architecture/backend.md` says that `dish` is public until M3, as `docs/architecture/README.md` does, and `wiki/GLOSSARY.md` defines the spice level and its four values · no test: the added sentences were read in the diff of the pages, and match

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

- `DATABASE_URL="${DATABASE_URL%/*}/test_spice_base_check" uv run alembic upgrade head`: exit `0`, rows `5` → `5`
- `DATABASE_URL="${DATABASE_URL%/*}/test_spice_base_check" uv run alembic upgrade head`: exit `0`, rows `5` → `5`

The database was built at `0002` by the base commit's migrations, copied into the backend container, and dropped afterwards. Its rows held null prices and coordinates, one name at two restaurants and in two cases, and the largest id and price. The first run is the schema change and backfill: four names with `cay` got level 2 and `Trái cây` got 0. The second run changed nothing. No down migration exists. Both runs are from before the merge of `dev`, which changed no migration, and `0003` has not changed since.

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
- `dish` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-dish-spice-level/live/dish-success-1.log`, commit `c55b599`
- `dish` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-dish-spice-level/live/dish-failure-1.log`, commit `c55b599`
- `import` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-dish-spice-level/live/import-failure-1.log`, commit `c55b599`
- `request-limit` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-dish-spice-level/live/request-limit-success-1.log`, commit `c55b599`
- `request-limit` failure: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-dish-spice-level/live/request-limit-failure-1.log`, commit `c55b599`
- `codegen` success: pass, exit 0 against 0, evidence `wiki/tasks/2026-12-22-dish-spice-level/live/codegen-success-1.log`, commit `c55b599`
<!-- live:end -->

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
