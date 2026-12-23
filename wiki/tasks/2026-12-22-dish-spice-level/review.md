# Review of dish-spice-level

> [!SUCCESS] Cleared
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `5` · Commit `c55b599b8c197db4053d56d3413a4ef239d0f57f` · Tree `e7a82d00549ab5c8a30b7b3b24ebcda5655fd58f`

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

- [x] (code-review) apps/backend/app/graphql/schema.py:161: the schema keeps graphql-core 3.3.1's default `MaxIntrospectionDepthRule`, which follows every fragment spread under `__schema` or `__type` again with no memo and runs synchronously on the event loop (predates this task: `main` has the same library version and no rule that replaces it; read in the library source, not run), so one unauthenticated request of about 1 KB, `{ __schema { types { ...f0 } } }` with 30 levels of fragments on `__Type` that each spread the next one twice and no alias, makes about 2^30 visits and stalls the single backend process, `health` included; fix: in an extension, swap that rule in `execution_context.validation_rules` for one that remembers each fragment name and depth it has checked, and add a doubled-spreads test under `__schema` · raised in round 3 · fixed in round 4
- [x] (code-review) apps/backend/app/graphql/schema.py:147: Strawberry's `MaxAliasesLimiter` follows every fragment spread again with no memo and runs synchronously on the event loop, so one unauthenticated request of about 1 KB, with 30 levels of doubled spreads and no alias at all, stalls the single backend process, `health` included, for about 18 minutes (extrapolated from the library's validator alone, which took 0.27 s at 18 levels and 729 bytes against 0.002 s for the default rules, and about 4 times longer every 2 levels); fix: replace it with a validation rule of our own that counts each aliased field written in the document once, without following spreads, and add a test with 40 levels of doubled spreads · fixed in round 2 · raised in round 2

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (code-review) apps/backend/app/graphql/schema.py:78: `RequestLimit` counts only fields, but `OverlappingFieldsCanBeMergedRule` compares the same fields again at every level of nested inline fragments, so an anonymous 2.4 KB request that passes both limits, `a: appInfo { x: dbSchemaVersion … } a: appInfo { x: __typename … }` with 49 repeats per side inside 99 nested `... { }`, held the event loop for 21 s in process with the default error log on and built a 36 MB reply (the same request was accepted before this fix, and docs/architecture/backend.md:457 names only bytes and arguments as still open); fix: set graphql-core's `overlapping_fields_can_be_merged.MAX_FIELD_COMPARISONS`, which its source documents as adjustable, from 250,000 to 5,000, which cut the same request to 0.5 s and still answers 100 `health` fields (4,950 comparisons), add a test with nested inline fragments, and say so in backend.md · accepted: the user chose on 2026-12-23 to close the whole class of validation stalls in a separate bug task, before dev is released to main; the weakness is on dev already
- [x] (code-review) apps/backend/app/graphql/schema.py:94: the early pass runs only the introspection refusal, and `AliasLimit` runs in the main pass beside `OverlappingFieldsCanBeMergedRule`, whatever `GRAPHQL_INTROSPECTION` is (predates this task without `AliasLimit`, and docs/architecture/backend.md:455 records the gap), so an anonymous `{a:appInfo{x:dbSchemaVersion …} a:appInfo{x:__typename …}}` with 350 repeats per side (10.9 KB) holds the event loop for 2.0 s in process and builds a reply of roughly 18 MB before its 702 aliases are refused; fix: run `AliasLimit` in the early `validate` call in both settings and drop the `AddValidationRules` entry, and correct backend.md:455, since graphql-core stops at 250,000 comparisons (600 repeats of `dish` with no alias took 1.5 s) · verified by a second agent, in process: real, and 43.4 s with Strawberry's error log on, which is the default; `AliasLimit` run first cut it to 0.012 s, but an alias-free conflict, `{ appInfo { dbSchemaVersion(a:1) … } appInfo { dbSchemaVersion(a:2) … } }` with 350 repeats per side (14.7 KB), still took 3.3 s with the log off, so the fix also needs a limit that does not depend on aliases · fixed in round 4 · raised in round 4
- [x] (code-review) apps/backend/app/graphql/schema.py:133: one unauthenticated request can repeat `dish` under thousands of aliases, each a database read on the thread pool, as `appMeta` already allows, so the database reads of other clients queue behind it; fix: add `MaxAliasesLimiter` to the schema's `extensions` at line 144 · fixed in round 1 · raised in round 1

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/backend/tests/test_importer_cli.py:243: the concurrent-import test catches only `OperationalError`, so an import that dies with another error ends its thread with a warning and the test still passes; fix: keep each thread's exception and assert that each import returned 0 or raised `OperationalError` · raised in round 1
- [ ] (code-review) apps/backend/app/graphql/schema.py:186: Strawberry's default error handling probably logs each `NOT_FOUND` of this public field at ERROR with a traceback (read from its default behaviour, not run), so probing ids would bury real faults; fix: confirm in the server log, then skip expected codes in `process_errors` · raised in round 1
- [ ] (standards) apps/backend/tests/test_graphql_dish.py:34: Duplicated Code, `UNREACHABLE_URL = "postgresql+psycopg://nobody:hunter2@127.0.0.1:1/missing"` is also at apps/backend/tests/test_dish_spice_level_migration.py:16; fix: move it to `conftest.py` · raised in round 1
- [ ] (standards) apps/backend/tests/test_importer_cli.py:122: Duplicated Code, the `insert into restaurants (code, name, address, ward, style, hours_known)` seed is written again at apps/backend/tests/test_dish_spice_level_migration.py:44 and :219; fix: one seeding helper in `conftest.py` · raised in round 1
- [ ] (code-review) apps/backend/tests/test_graphql_dish.py:274: the stall test uses 22 levels and a 2 s limit, while the old limiter's timing puts it near 4 s at 22 levels, so a machine about twice as fast would pass with an unmemoized traversal restored; fix: raise it to about 26 levels · raised in round 3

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

- the stall of the open 🟡 against a running server with a concurrent `health`: it was measured in process, through `schema.execute` beside a timer on the same event loop, while other checks ran on the machine
- the full suites, lint, and build on the fixed code, which the caller runs in parallel: this round ran only tests/test_graphql_dish.py and tests/test_introspection.py, 59 passed
- denial of service by `security-review`, which leaves it out of its scope, so only `code-review` and this round's measurements cover it
- "Codegen drift" with the `dish` field in the schema, which CI runs after a push
- the variables set in the Render dashboard, which the repository cannot show

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: with `GRAPHQL_INTROSPECTION` unset and with it `on`, 101 fields and the two conflicting requests of round 4 are refused with `BAD_REQUEST` before the field comparison runs, and 100 fields are answered (tests/test_graphql_dish.py, passed in this round).
- Evidence: with `GRAPHQL_INTROSPECTION` unset, the nested `__schema` request of round 3 is refused (tests/test_introspection.py, passed in this round; 0.001 s at 30 levels when round 4 measured it).
- Evidence: with `GRAPHQL_INTROSPECTION=on`, the nested request still doubled its cost at each level in round 4 (0.007 s at 12 levels, 0.059 s at 16), and this fix does not count spreads; docs/deploy.md accepts that for local and CI only.
- Evidence: neither render.yaml nor apps/backend/Dockerfile sets `GRAPHQL_INTROSPECTION`, so production refuses introspection by default.
- Evidence: `0003` ran on a database at the base schema holding 5 rows, exit 0, rows 5 to 5, and a second run changed nothing (test-report.md, Migration). This round's fix does not touch the migration.
- Evidence: a failed, a concurrent, and an unreachable migration, and the start command of the Dockerfile, are covered by apps/backend/tests/test_dish_spice_level_migration.py, in the run of 224 backend tests the caller reported on `c55b599`, before this fix.
- Before rollout: confirm in the Render dashboard that `GRAPHQL_INTROSPECTION` is not set, since the value `on` reopens the stall of round 3.
- Before rollout: wiki/SCOPE.md has no section on how a release reaches production, who watches it, and what triggers a rollback; record the last two, since docs/deploy.md covers only the first.
- Before rollout: plan to recover by a forward fix that keeps `0003`, never by Render's rollback or a revert of the merge, because an older image cannot start once the database records `0003` (plan.md, Rollback, read in Alembic's source and not run); docs/deploy.md does not say this.
- Before rollout: watch the deploy until the new version is healthy, since an older instance still serving after a failure past the migration would not start again after a restart.
- Before rollout: confirm a Supabase backup can be restored, the recovery wiki/CONVENTIONS.md names, and that production holds no dish, which rests on the owner's answer and was not counted.
- Before rollout: add `do_cay` to the owner's import file before the next import, since a 15-column file is refused.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
