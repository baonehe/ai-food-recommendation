# Review of 2026-11-05-fastapi-app-title

> [!SUCCESS] Cleared
> Created `2026-11-05` · Updated `2026-11-05` · Skills `accessibility · api · comments · convention · correctness · design · requirement · security` · Reviewer `bao-reviewer` · Round `1` · Commit `17c87170c68056c01a48e2ac81c9b98b7716d864`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, bao-reviewer when
     /b-review dispatched it. Only a task:n-a review says none.
     Round counts the /b-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran, the point the next round diffs from. -->

The review covers `apps/backend/app/main.py` and `apps/backend/tests/test_app_title.py`, the plan's committed scope. The uncommitted frontend files in the working tree belong to task `2026-11-03-frontend-typed-query`, and the user excluded them. `skill-select.sh` picked `accessibility` from those files, so that domain had no file to check.

## 🔴 Blocking
<!-- Must be fixed before /b-ship. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security) file:line: finding`. Tick to
     `- [x] (security) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     skill that raised the finding, and /b-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (design) apps/backend/tests/test_app_title.py:9: the `client` fixture repeats the one in `apps/backend/tests/test_app_info.py:17-19`. A shared fixture in `apps/backend/tests/conftest.py` would let the next backend test file skip it. The plan chose to mirror the fixture, and `conftest.py` sits outside this task's scope.

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /b-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- (api, security) `api/common/authentication.md` → `/b-knowledge api common authentication`
- (api, security) `api/common/authorization.md` → `/b-knowledge api common authorization`
- (api) `api/common/conventions.md` → `/b-knowledge api common conventions`
- (api) `api/common/error-codes.md` → `/b-knowledge api common error-codes`
- (correctness) `domain/` → `/b-knowledge domain`
- (design) `modules/` → `/b-knowledge modules`
