# Review of 2026-11-05-graphql-health-field

> [!SUCCESS] Cleared
> Created `2026-11-05` · Updated `2026-11-05` · Skills `api · comments · convention · correctness · design · requirement · security` · Reviewer `bao-reviewer` · Round `1` · Commit `17c87170c68056c01a48e2ac81c9b98b7716d864`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, bao-reviewer when
     /b-review dispatched it. Only a task:n-a review says none.
     Round counts the /b-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran, the point the next round diffs from. -->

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

- [ ] (design) apps/backend/tests/test_health.py:10-24: `UNREACHABLE_URL`, the `client` fixture, and the `unreachable_database` fixture are copied line for line from `apps/backend/tests/test_app_info.py:14-28`. A third test file would copy them again, and a change to how the engine cache is reset would need an edit in every copy. A shared `apps/backend/tests/conftest.py` would hold one copy. That file is outside this task's scope, as the Risks section of `plan.md` says, so it fits a follow-up task.

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /b-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- api/common/authentication.md (api, security) → /b-knowledge api common authentication
- api/common/authorization.md (api, security) → /b-knowledge api common authorization
- api/common/conventions.md (api) → /b-knowledge api common conventions
- api/common/error-codes.md (api) → /b-knowledge api common error-codes
- domain/ (correctness) → /b-knowledge domain
- modules/ (design) → /b-knowledge modules
