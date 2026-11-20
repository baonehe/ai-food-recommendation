# Review of rename-db-schema-version

> [!WARNING] Findings open
> Created `2026-11-18` · Updated `2026-11-18` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `05943f644c130b5bcd9c1a83d1a14b0d3545f9b6` · Tree `95cb40bc23b48ed307f375e7e69953a0648d58f0`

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

- [ ] (spec) apps/backend/app/graphql/schema.py:46: the rename removes the GraphQL field `schemaVersion`, which the frontend still uses at `apps/frontend/src/app/page.tsx:8` and `:31`, `apps/frontend/src/graphql/app-info.graphql:3`, and the committed types at `apps/frontend/src/gql/graphql.ts:22` and `:32`. `requirement.md:8` limits the rename to the backend, and `plan.md:46` searched only `apps/backend` for dependents. The code-review and standards sources raise the same break. The standards source adds that commit 05943f6 is a plain `feat:` with no `!` and no `BREAKING CHANGE:` footer for a removed public field, which breaks `knowledge-base/CONVENTIONS.md:40` ("A commit message follows Conventional Commits."). So after `docker compose up` the page's `query AppInfo { appInfo { schemaVersion } }` gets `errors[].extensions.code` `BAD_REQUEST`, `postQuery` returns that code, and the app's only page shows "Something went wrong. Try again in a moment." in place of "Schema version: 1". The `page.test.tsx` tests mock the old shape and stay green, `npm run codegen` fails validation on `app-info.graphql:3`, and the setup check in `knowledge-base/operations/setup.md:29` and `:30` no longer prints its expected output

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (standards) apps/backend/tests/test_app_info.py:95: Duplicated Code. The new test repeats `body = response.json()` and `assert [error["extensions"]["code"] for error in body["errors"]] == ["BAD_REQUEST"]` from `test_an_invalid_query_reports_bad_request` at lines 88 to 92 and changes only the query string, so one parametrized test could cover both. The code-review source adds that the test checks neither the HTTP status nor that `data` is null, unlike the error tests at lines 50 and 64
- [ ] (code-review) knowledge-base/tasks/2026-11-18-rename-db-schema-version/plan.md:46: the blast radius searched only `apps/backend` for `schema_version`, `schemaVersion`, and `AppInfo(`. A search of the whole repository also finds the four frontend files and `knowledge-base/operations/setup.md:29` named in the 🔴 finding above

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) knowledge-base/tasks/README.md:17: the range adds three 2026-11-13 task lines at lines 17 to 19 and rewrites `/b-learn` to `/baozi-learn` on two older lines, none of which traces to this task. The file says `.claude/scripts/task-dashboard.sh` generates it, so these lines are that script's output after the Baozi upgrade at 7d5ce7f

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

- The backend and frontend test suites, which this review did not run. `requirement.md:19` ("Every other test in `apps/backend/tests/` still passes") needs a run from `/baozi-test`
- The 🔴 failure in a running app. It is read from `page.tsx`, `graphql-client.ts`, and the new backend test at `test_app_info.py:95`. Neither a browser load of the page nor `npm run codegen` ran
