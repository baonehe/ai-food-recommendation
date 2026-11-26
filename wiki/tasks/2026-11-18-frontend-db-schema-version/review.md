# Review of frontend-db-schema-version

> [!SUCCESS] Cleared
> Created `2026-11-18` · Updated `2026-11-18` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `6b015d063d9f23185a2d1f47c9230f02923cfdc4` · Tree `3503767ce24a1bdb2829239c751e58189f123b11`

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
<!-- Must be fixed before /baozi-handover. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security-review) file:line: finding`. Tick to
     `- [x] (security-review) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     source that raised the finding, one of code-review, security-review,
     spec, and standards, and /baozi-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (code-review) apps/frontend/src/gql/graphql.ts:28: codegen also wrote `health`, `serverDate`, `serverTime`, and `serverWeekday` on `Query`, which shows the committed file had drifted from the backend schema before this task. No command in `operations/commands.md` checks that `graphql.ts` matches the schema, so the next backend rename or removal leaves `tsc` and the mocked page tests green and breaks only the running page, as commit 05943f6 did. The spec source raised the same fields as output nobody asked for, and keeping them is right under Q3 at `requirement.md:40`. A check that reruns codegen and fails on a diff belongs in its own task
- [ ] (code-review) knowledge-base/tasks/2026-11-18-frontend-db-schema-version/progress.md:3: all five breakdown items are ticked, but the status is still `In progress`, and `steps.yml` keeps `implement.status: In progress`. The template comment at `progress.md:6` says the status is Complete once every item is ticked, so `task-list.sh` reports the task as `implementing` and points the next step at `/baozi-implement`

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (standards) apps/frontend/src/app/page.tsx:8: Duplicated Code and Shotgun Surgery. The query text lives in `APP_INFO_QUERY` and in `src/graphql/app-info.graphql:3`, so this rename had to edit both by hand. The duplication predates the change, `requirement.md:16` names both copies, and the test `sends the AppInfo document that codegen typed` at `page.test.tsx:84` catches drift. The code-review source raised the same point and proposes a generated `AppInfoDocument`, which needs `codegen.ts` and `package.json`, outside this scope, as `progress.md:54` records
- [ ] (spec) apps/frontend/src/app/page.test.tsx:18: the shared fixture `APP_INFO_RESPONSE` typed `satisfies { data: AppInfoQuery }` is a test-only refactor that `requirement.md:12` ("The tests in `page.test.tsx` will mock the new name.") did not ask for. It changes no runtime behaviour, makes `tsc` flag the fixture after the next field rename, and `progress.md:52` logs it
- [ ] (code-review) apps/frontend/src/app/page.tsx:31: every mock and the database row hold the value `"1"`. A page that read another field already fails the value tests with the alert, so only a hard-coded `"1"` would pass them. A distinct mock value such as `"42"` in `APP_INFO_RESPONSE` would pin the field
- [ ] (code-review) knowledge-base/tasks/2026-11-18-frontend-db-schema-version/plan.md:30: step 5 names `http://localhost:3000`, and the live check ran on port 1001 from the local `.env`. The tracked `.env.example:6` sets `FRONTEND_PORT=3000` and `operations/commands.md` documents the override, so the plan matches the project defaults, and `progress.md:33` records the local port
- [ ] (code-review) knowledge-base/tasks/2026-11-18-frontend-db-schema-version/plan.md:55: `None: Compose starts...` joins two clauses with a colon, against rule 14 of `.claude/rules/writing.md`. The plan template at `.claude/templates/task-lifecycle/plan.md:66` asks for `None:` with a reason, and four other plans use the same form, so a fix belongs in the template
- [ ] (code-review) knowledge-base/tasks/2026-11-18-frontend-db-schema-version/progress.md:30: the first entry under **Decisions made without asking** records the red and green test runs of item 1, not a reversible decision, and `/baozi-handover` copies the section into the summary. The red run belongs with item 1 or under **Noticed**

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-knowledge command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->

## Not checked
<!-- One line per part the reviewer could not read or run, such as a caller in
     generated code, a load the repo never states, or a test that needs a
     service that was down. Leave it empty when everything was read and run.
     review-gate.sh does not require this section. -->

- `npm test`, `npm run lint`, `npm run format:check`, `npx tsc --noEmit`, and `npm run codegen` were not rerun in this review. The spec source read their results in `progress.md:30-33`, which covers acceptance criteria 2 and 6 (`requirement.md:17` and `:21`)
- The live check of acceptance criterion 7 (`requirement.md:22`) was not repeated. `progress.md:33` records a render of `Schema version: 1` that matched `app_meta`
