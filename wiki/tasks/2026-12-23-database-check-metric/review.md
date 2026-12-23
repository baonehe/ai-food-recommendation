# Review of database-check-metric

> [!SUCCESS] Cleared
> Created `2026-12-23` · Updated `2026-12-23` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-code-reviewer` · Round `1` · Commit `db216669ed6ae57e611d7ddcdd071f8d18d8381a` · Tree `16317b229e287fb7f14eb9d0df92f5fcd6c08353`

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

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

## 🟢 Suggestion
<!-- Optional. -->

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

- `python3 tests/test_ci_workflow.py`, which this review did not run because `wiki/operations/commands.md` does not record it. Its new tests were read, and `test-report.md` records 8 passed
- the frontend suite, the production build, and the Codegen drift step of CI, which this review did not run. `test-report.md` records 39 frontend tests passed
- the settings and the log viewer of the Render service, including the value of `WEB_CONCURRENCY`, which the repository does not set

## Rollout review
<!-- Use Evidence and Before rollout bullets as /baozi-review describes.
     Leave empty when rollout does not apply. -->

- Evidence: the diff adds one GraphQL field and one in-memory count, with no migration, flag, or changed deploy step, so reverting the commit undoes it, as **Rollback** in `plan.md` says
- Evidence: `docs/deploy.md:26` and `render.yaml:10` record that Render deploys the backend from `main` once the checks pass
- Before rollout: confirm on Render that `WEB_CONCURRENCY` is unset or 1, since each extra Uvicorn process keeps its own count. After the deploy, send the query of `docs/deploy.md:51` several times and check that `since` stays the same
- Before rollout: record who watches a release and what triggers a rollback in `wiki/SCOPE.md`, which has no `How a release reaches production, who watches it, and what triggers a rollback` section, with `/baozi-wiki scope`

## Related

<!-- Link each page a reader goes to next. Keep None when no page is related. -->

None
