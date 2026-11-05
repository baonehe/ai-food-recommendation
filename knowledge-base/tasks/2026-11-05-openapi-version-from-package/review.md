# Review of openapi-version-from-package

> [!SUCCESS] Cleared
> Created `2026-11-05` · Updated `2026-11-05` · Skills `comments · convention · correctness · design · requirement` · Reviewer `bao-reviewer` · Round `2` · Commit `bc13c83c804d0bdc6813d294a7a04be8f767f166`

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

- [x] (correctness) apps/backend/tests/test_app_version.py:35: `test_openapi_document_carries_the_project_version` passes with `version=` removed from `apps/backend/app/main.py:12`, because `[project].version` is `0.1.0`, which is also FastAPI's default. `progress.md` records this under Noticed. The test meets `requirement.md:41` as written. No test fails today if the wiring in `main.py` is lost, and the `9.9.9` test covers only the reader. A test that sets `app.version.PYPROJECT_PATH` to a temporary file holding `9.9.9`, reloads `app.main`, and reads `info.version` would catch it. `requirement.md:50` keeps the real file at `0.1.0`, so changing that value is not an option. · fixed in round 2

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /b-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- domain/ (correctness) → /b-knowledge domain
- modules/ (design) → /b-knowledge modules
