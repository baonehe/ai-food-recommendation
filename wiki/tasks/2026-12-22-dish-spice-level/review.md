# Review of dish-spice-level

> [!WARNING] Findings open
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `3` · Commit `67416b6b87adb780c83b4b033749303cf5cebd17` · Tree `9b7ee11449535f96b56acae971103af88ccd61b5`

<!-- `baozi task-advance` writes the status line from state.yml, Cleared once no
     🔴 below is unticked. review-gate.sh reads the checkboxes, not that line.
     Set Updated on rewrite.
     Reviewer names the agent that wrote this review, baozi-code-reviewer when
     /baozi-review dispatched it. Only a task:n-a review says none.
     Round counts the /baozi-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran. Tree is the working tree as it stood then, from
     review-delta.sh --snapshot, and the next round diffs from it, so
     uncommitted fixes do not stay in every later delta. A review.md with
     no Tree diffs from Commit. -->

## 🔴 Blocking
<!-- Must be fixed before the handover step of /baozi-build. One task-list
     item per finding, each starting with the domain in parentheses, then
     file:line, e.g.
     `- [ ] (security-review) file:line: finding`. Tick to
     `- [x] (security-review) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     source that raised the finding, one of code-review, security-review,
     spec, and standards, and /baozi-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

- [ ] (code-review) apps/backend/app/graphql/schema.py:161: the schema keeps graphql-core 3.3.1's default `MaxIntrospectionDepthRule`, which follows every fragment spread under `__schema` or `__type` again with no memo and runs synchronously on the event loop (predates this task: `main` has the same library version and no rule that replaces it; read in the library source, not run), so one unauthenticated request of about 1 KB, `{ __schema { types { ...f0 } } }` with 30 levels of fragments on `__Type` that each spread the next one twice and no alias, makes about 2^30 visits and stalls the single backend process, `health` included; fix: in an extension, swap that rule in `execution_context.validation_rules` for one that remembers each fragment name and depth it has checked, and add a doubled-spreads test under `__schema`
- [x] (code-review) apps/backend/app/graphql/schema.py:147: Strawberry's `MaxAliasesLimiter` follows every fragment spread again with no memo and runs synchronously on the event loop, so one unauthenticated request of about 1 KB, with 30 levels of doubled spreads and no alias at all, stalls the single backend process, `health` included, for about 18 minutes (extrapolated from the library's validator alone, which took 0.27 s at 18 levels and 729 bytes against 0.002 s for the default rules, and about 4 times longer every 2 levels); fix: replace it with a validation rule of our own that counts each aliased field written in the document once, without following spreads, and add a test with 40 levels of doubled spreads · fixed in round 2 · raised in round 2

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (code-review) apps/backend/app/graphql/schema.py:133: one unauthenticated request can repeat `dish` under thousands of aliases, each a database read on the thread pool, as `appMeta` already allows, so the database reads of other clients queue behind it; fix: add `MaxAliasesLimiter` to the schema's `extensions` at line 144 · fixed in round 1 · raised in round 1

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/backend/tests/test_importer_cli.py:243: the concurrent-import test catches only `OperationalError`, so an import that dies with another error ends its thread with a warning and the test still passes; fix: keep each thread's exception and assert that each import returned 0 or raised `OperationalError` · raised in round 1
- [ ] (code-review) apps/backend/app/graphql/schema.py:153: Strawberry's default error handling probably logs each `NOT_FOUND` of this public field at ERROR with a traceback (read from its default behaviour, not run), so probing ids would bury real faults; fix: confirm in the server log, then skip expected codes in `process_errors` · raised in round 1
- [ ] (standards) apps/backend/tests/test_graphql_dish.py:33: Duplicated Code, `UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"` is also at apps/backend/tests/test_dish_spice_level_migration.py:16; fix: move it to `conftest.py` · raised in round 1
- [ ] (standards) apps/backend/tests/test_importer_cli.py:122: Duplicated Code, the `insert into restaurants (code, name, address, ward, style, hours_known)` seed is written again at apps/backend/tests/test_dish_spice_level_migration.py:44 and :219; fix: one seeding helper in `conftest.py` · raised in round 1
- [ ] (code-review) apps/backend/tests/test_graphql_dish.py:210: the stall test uses 22 levels and a 2 s limit, while the old limiter's timing puts it near 4 s at 22 levels, so a machine about twice as fast would pass with an unmemoized traversal restored; fix: raise it to about 26 levels

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-wiki command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

- api/common/authorization.md → /baozi-wiki api common
- api/common/authentication.md → /baozi-wiki api common
- api/common/conventions.md → /baozi-wiki api common

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- whether the running server logs a `NOT_FOUND` of `dish` at ERROR level, since no server log was read
- the full suite after the fixes of rounds 1 and 2: this round ran only apps/backend/tests/test_graphql_dish.py, and test-report.md records the run before those fixes
- the introspection stall of the open 🔴 against the running server, since no command of wiki/operations/commands.md sends a query of one's own: it was read in the library source

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: `0003` ran on a database at the base schema holding 5 rows, exit 0, rows 5 to 5, and a second run changed nothing (test-report.md, Migration).
- Evidence: a failed, a concurrent, and an unreachable migration, and the start command of the Dockerfile, are covered by apps/backend/tests/test_dish_spice_level_migration.py, in a run of 241 passed (test-report.md).
- Evidence: after the fix of round 2, the `check:` line of wiki/operations/commands.md exited 0 and apps/backend/tests/test_graphql_dish.py passed 32 of 32, both run in this round.
- Before rollout: wiki/SCOPE.md has no section on how a release reaches production, who watches it, and what triggers a rollback; record the last two, since docs/deploy.md covers only the first.
- Before rollout: plan to recover by a forward fix that keeps `0003`, never by Render's rollback or a revert of the merge, because an older image cannot start once the database records `0003` (plan.md, Rollback, read in Alembic's source and not run); docs/deploy.md does not say this.
- Before rollout: watch the deploy until the new version is healthy, since an older instance still serving after a failure past the migration would not start again after a restart.
- Before rollout: confirm a Supabase backup can be restored, the recovery wiki/CONVENTIONS.md names, and that production holds no dish, which rests on the owner's answer and was not counted.
- Before rollout: add `do_cay` to the owner's import file before the next import, since a 15-column file is refused.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
