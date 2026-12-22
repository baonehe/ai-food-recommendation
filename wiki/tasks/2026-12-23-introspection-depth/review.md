# Review of introspection-depth

> [!SUCCESS] Cleared
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `2` · Commit `67416b6b87adb780c83b4b033749303cf5cebd17` · Tree `c3b82034c7c2f2fa5c4d776bccb5494c6ee92201`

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

- [x] (security-review) apps/backend/app/graphql/schema.py:70-77: the refusal rule runs beside the other validation rules, and `OverlappingFieldsCanBeMergedRule` builds one error with a node for every conflicting pair before the refusal ends the request, so with `GRAPHQL_INTROSPECTION` unset an anonymous `{a:__schema{x:b …} a:__schema{x:c …}}` with 150 repeats per side (1227 bytes) held the event loop for 1.3 s in process and returned 2.6 MB, growing faster than the square of the repeats, which breaks `requirement.md` line 12, "can no longer hold up other requests in production"; fix: in an `on_validate` hook, run `validate` with `NoSchemaIntrospectionCustomRule` alone and `max_errors=1`, and put any errors in `execution_context.pre_execution_errors` so the full rule set is skipped (the same query then took 0.007 s) · fixed in round 1 · raised in round 1

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (spec) apps/backend/tests/test_introspection.py:75-77: the test checks only the refusal, not that the slow rule is gone, so replacing the extension with Strawberry's `DisableIntrospection`, which `docs/architecture/backend.md` line 459 calls unsafe, still returns `BAD_REQUEST` at 16 levels and passes while the reported defect is back; fix: in this test, monkeypatch `MaxIntrospectionDepthRule.__init__` to raise, so the test fails whenever the rule runs · fixed in round 1 · raised in round 1
- [x] (security-review) docs/architecture/backend.md:453: the text says a backend is open to both requests again with the variable on, and never says that ordinary queries stay unbounded with it off, so a reader takes production as protected while `{a:appInfo{x:b …} a:appInfo{x:c …}}` of 825 bytes still holds the event loop for 0.45 s; fix: add one sentence that validation of ordinary queries has no bound yet, and name `OverlappingFieldsCanBeMergedRule` · also raised by code-review · fixed in round 1 · raised in round 1

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) docs/architecture/backend.md:453: the text does not say that a misplaced `__schema`, such as one under the scalar `health`, passes the early refusal, because `NoSchemaIntrospectionCustomRule` needs a resolved field type, so a reader takes every request with `__schema` as cheap to refuse, while `{health{a:__schema{x:b …} a:__schema{x:c …}}}` still reaches `OverlappingFieldsCanBeMergedRule` and costs about as much as the same query with an unknown field name; fix: add to line 455 that a misplaced `__schema` counts as a query without introspection · also raised by security-review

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

- AC1 and the time limits of AC3 on a running server, with a concurrent `health`: this round measured only in process, through `schema.execute` with log output off. `test-report.md` predates this fix
- The full backend and frontend suites after this fix: only `tests/test_introspection.py` ran, 18 passed
- "Codegen drift" in CI, which runs only after a push. `progress.md` records a local codegen run with no changed file
- The variables set in the Render dashboard, and the memory limit of its free plan

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: neither `render.yaml` nor `apps/backend/Dockerfile` sets `GRAPHQL_INTROSPECTION`, and only the exact value `on` enables introspection (`apps/backend/app/graphql/schema.py:70`), so production refuses it by default.
- Evidence: with the variable unset, in process in the local container, the conflicting-alias request of round 1 (1226 bytes) was refused in 0.006 s with 317 bytes of errors, and the nested request at 30 levels in 0.001 s.
- Evidence: the change touches `apps/backend/`, so the build filter of `render.yaml` lets Render rebuild. The rollback in `plan.md` is a revert with no database step, and it reopens the defect.
- Before rollout: ask the user to decide on ordinary queries. `requirement.md` line 47 puts their limits out of scope, but round 1 measured an 825-byte query without introspection that held the event loop for 0.45 s, so production stays exposed to that effect after this hotfix. `plan.md` line 106 accepted the risk on a measurement of 0.33 s for 5.6 KB.
- Before rollout: confirm in the Render dashboard that `GRAPHQL_INTROSPECTION` is not set, since the repository cannot show it.
- Before rollout: release `dev` to `main`, since production is protected only then. That release also carries the unreleased `databaseReachable`.
- Before rollout: after the deploy, check that `{ health }` answers and that the small query `{ __schema { queryType { name } } }` is refused. Never send a blocking request there, as C1 requires.
- Before rollout: `wiki/SCOPE.md` does not record how a release reaches production, who watches it, and what triggers a rollback. `docs/deploy.md` covers only the release path.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
