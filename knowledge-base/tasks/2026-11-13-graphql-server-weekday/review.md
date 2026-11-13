# Review of graphql-server-weekday

> [!SUCCESS] Cleared
> Created `2026-11-13` · Updated `2026-11-13` · Skills `api · comments · convention · correctness · design · requirement · security` · Reviewer `baozi-reviewer` · Round `1` · Commit `8d393f3c8dde9f4aa2d37df62b8354a232ce48ed` · Tree `67368b3563705c31d676c3fcc421722975045f8a`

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
<!-- Must be fixed before /baozi-ship. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security) file:line: finding`. Tick to
     `- [x] (security) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     skill that raised the finding, and /baozi-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [ ] (design) apps/backend/tests/test_server_weekday.py:11: `UNREACHABLE_URL` and the `client` and `unreachable_database` fixture pair on lines 24-35 repeat `apps/backend/tests/test_server_date.py:12-27` line for line, and the same fixture pair already sits in `test_server_time.py`, `test_health.py`, and `test_app_info.py`. A `tests/conftest.py` would hold them once. The plan's Risks section names this and keeps `conftest.py` out of scope. The same finding was raised on `2026-11-13-graphql-server-date`, so this is the second task in a row to add a copy, and it fits a follow-up task

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /baozi-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- api/common/authentication.md (api, security) → /baozi-knowledge api common authentication
- api/common/authorization.md (api, security) → /baozi-knowledge api common authorization
- api/common/conventions.md (api) → /baozi-knowledge api common conventions
- api/common/error-codes.md (api) → /baozi-knowledge api common error-codes
- domain/ (correctness) → /baozi-knowledge domain
- modules/ (design) → /baozi-knowledge modules
