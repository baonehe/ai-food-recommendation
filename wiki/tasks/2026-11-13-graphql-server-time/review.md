# Review of graphql-server-time

> [!SUCCESS] Cleared
> Created `2026-11-13` · Updated `2026-11-13` · Skills `agent-config · api · comments · convention · correctness · design · performance · requirement · security` · Reviewer `baozi-reviewer` · Round `1` · Commit `285421eb903fb569d85b6cab9b4441a050a546f3` · Tree `dc4535403e75038dba210e21f30539bd4a1216ff`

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

- [ ] (design) apps/backend/tests/test_server_time.py:11: `UNREACHABLE_URL` and the `client` and `unreachable_database` fixtures on lines 11 to 25 copy `apps/backend/tests/test_health.py:10-24` line for line, so a change to how a test points at a dead database must be made in both files. Moving them to `apps/backend/tests/conftest.py` removes the copy. The plan's Risks and the Decisions made without asking in `progress.md` record this choice, because a `conftest.py` was outside the scope.

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /baozi-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- api/common/authentication.md (api, security): `/baozi-knowledge api common authentication`
- api/common/authorization.md (api, security): `/baozi-knowledge api common authorization`
- api/common/conventions.md (api): `/baozi-knowledge api common conventions`
- api/common/error-codes.md (api): `/baozi-knowledge api common error-codes`
- domain/ (correctness): `/baozi-knowledge domain`
- modules/ (design): `/baozi-knowledge modules`

The api and security domains ran in degraded mode against these missing pages and found no inconsistency within the diff. The new field adds to `Query` and removes or narrows nothing, and the one error path it can reach, `BAD_REQUEST` for a sub-selection, is the code `CodedErrors` already returns for `health`.

Comments: 0 read, 0 decision, 0 code, 0 contract
