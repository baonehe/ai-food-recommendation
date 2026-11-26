# Review of graphql-app-name

> [!SUCCESS] Cleared
> Created `2026-11-26` · Updated `2026-11-26` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `4d826e57fc1fd93d41a6434cb992d3ca38addf44` · Tree `8b10f974d6d6a56bbe692199b87d99f355f41a49`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway with
     `task-step.sh --set . <task> review <status>`. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, baozi-reviewer when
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

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (spec) apps/frontend/src/app/page.test.tsx:247-257: requirement.md:53 and :77 say the mocks in `page.test.tsx` gain `appName`, but the mocks of "appInfo is null" (line 247) and "only the old schemaVersion field" (line 257) still lack it, so each now reaches the alert through the missing `appName` and no longer tests its own case. Deleting the `dbSchemaVersion == null` check at page.tsx:33 would leave both tests passing while the page renders "Schema version: undefined"
- [ ] (code-review) apps/backend/app/graphql/schema.py:36: the added `APP_NAME` line and the `app_name` resolver shift the code that wiki/ARCHITECTURE.md cites by line, so wiki/ARCHITECTURE.md:57 sends a reader to `schema.py:109`, now `def app_version`, for the `appMeta` key check at line 114, and wiki/ARCHITECTURE.md:56 cites `CodedErrors` at 44-60, now 45-61

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/frontend/src/app/page.tsx:8: the one `AppInfo` request now asks for `appName`, so a frontend deployed ahead of the backend gets a BAD_REQUEST for the unknown field and shows "Something went wrong" in place of the schema version it showed before. Deploy the backend first once deploys exist
- [ ] (standards) apps/backend/tests/test_graphql_app_name.py:11-25: Duplicated Code, `UNREACHABLE_URL` and the `unreachable_database` fixture are now copied into a tenth test file, such as `test_graphql_app_version.py:12-27`. A shared fixture in `tests/conftest.py` would hold them once

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-wiki command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- the `.claude/` and `wiki/` paths in the branch diff that security-review read against `origin`, which come from the Baozi upgrade commits and lie outside this task's range

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: review-sources.sh named `migration` from the plan's Rollback line "No data, migration, or configuration changes" (plan.md:152). The diff has no migration, flag, or config change, so a revert of the commit undoes it.
- Evidence: wiki/operations/commands.md:21 says deploy to Vercel and Render is still a later task, so no production release exists to order. Once one does, the backend must ship before the frontend, as the 🟢 finding at page.tsx:8 says.
- Evidence: an in-memory run of codegen against the running backend, formatted with the project Prettier config, matched `apps/frontend/src/gql/graphql.ts` byte for byte, so the CI step `Codegen drift` (ci.yml:36-39) should pass.

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
