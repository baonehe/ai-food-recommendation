# Review of graphql-server-year

> [!SUCCESS] Cleared
> Created `2026-11-16` · Updated `2026-11-16` · Skills `code-review · security-review · spec · standards` · Reviewer `baozi-reviewer` · Round `1` · Commit `1464b6655328a896534c203e22e2df2256f61d9d` · Tree `2bb42c771f88c56dbd97c50e29ce56ae6652256f`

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

- [ ] (code-review) apps/backend/tests/test_server_year.py:15: `UNREACHABLE_URL` on line 11 and the `client` and `unreachable_database` fixtures on lines 14-25 repeat word for word the block in `test_server_date.py`, `test_server_time.py`, `test_server_weekday.py:11,23-35`, `test_health.py`, and `test_app_info.py`, so the suite now holds six copies. A change to the engine cache reset or to the unreachable URL means editing six files, and a missed copy keeps `get_engine` cached against the wrong `DATABASE_URL` in that file. The standards source raised the same block as Duplicated Code and Shotgun Surgery. The plan's Risks keep `conftest.py` out of this task's scope, so moving the block into `apps/backend/tests/conftest.py` fits a follow-up task

## 🟢 Suggestion
<!-- Optional. -->

- [ ] (standards) apps/backend/tests/test_server_weekday.py:12: `EXPECTED_NAMES` repeats `WEEKDAY_NAMES` from `apps/backend/app/graphql/schema.py:10-18`. The copy lets the test catch a wrong name in the schema's table, so keeping it is a fair choice. Both tuples came from commit 7febc86 of the shipped task `2026-11-13-graphql-server-weekday`, not from this task

## Standards not recorded
<!-- One line per standards page that is missing or unfilled, plus the
     /baozi-knowledge command that would fix it, and one line per source
     that did not run, with the reason. review-gate.sh refuses a standards
     review that leaves out CONVENTIONS.md or ARCHITECTURE.md when either
     is unrecorded. -->
