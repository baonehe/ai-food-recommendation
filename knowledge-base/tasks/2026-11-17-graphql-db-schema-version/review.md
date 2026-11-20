# Review of graphql-db-schema-version

> [!SUCCESS] Cleared
> Created `2026-11-18` · Updated `2026-11-18` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `ca54e853b877423e65592869612b6f8d77ea00ba` · Tree `30e5c79df1ab42ebdcaa2d653101d46a52121dba`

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

- [ ] (code-review) knowledge-base/tasks/2026-11-17-graphql-db-schema-version/steps.yml:19: `implement.status` still says `In progress`, while the Document Status of `progress.md` says `Complete` and every breakdown item is ticked. `task-step.sh --note` reports the mismatch. The callout was edited by hand, and `task-step.sh --set . 2026-11-17-graphql-db-schema-version implement Complete` is the only writer that keeps both in step.

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (code-review) apps/backend/tests/test_app_info.py:43: `test_app_info_reports_bad_request_for_the_old_schema_version_field` repeats `test_an_invalid_query_reports_bad_request` at line 98 with only the query changed. One `pytest.mark.parametrize` over both queries would keep the `BAD_REQUEST` check in one place. The plan names the test, and a parametrized case still satisfies it.
- [ ] (code-review) knowledge-base/tasks/2026-11-17-graphql-db-schema-version/progress.md:52: the simplify pass read `20812b8..HEAD`, the `origin/HEAD` range, while `scope-check.sh` and this review measure from the `Started at` commit `e1e9455`. Its notes mix in items from the graphql-app-version task.
- [ ] (code-review) knowledge-base/tasks/2026-11-17-graphql-db-schema-version/progress.md:26: **Decisions made without asking** is empty, and the choice of the simplify range sits under **Noticed** instead, so `/baozi-handover` does not copy it into the summary.
- [ ] (code-review) knowledge-base/tasks/2026-11-17-graphql-db-schema-version/progress.md:48: "repeats in about 11 places" estimates a count that a search measures exactly, against the project rule "Measure; never estimate".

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
