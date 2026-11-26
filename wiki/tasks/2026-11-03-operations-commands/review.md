# Review of 2026-11-03-operations-commands

> [!SUCCESS] Cleared
> Created `2026-11-11` · Updated `2026-11-11` · Skills `comments · convention · correctness · design · requirement` · Reviewer `bao-reviewer` · Round `3` · Commit `c03b428197076b23b0671440b2cebf22c2e9871e`

<!-- Status: Findings open while any 🔴 below is unticked · Cleared once none
     is · Not applicable when nothing changed. review-gate.sh reads the
     checkboxes, not this line. Keep it honest anyway. Set Updated on rewrite.
     Reviewer names the agent that wrote this review, bao-reviewer when
     /b-review dispatched it. Only a task:n-a review says none.
     Round counts the /b-review runs on this task: 1 for the first, one more
     each time it rewrites this file. Commit is git rev-parse HEAD when
     the round ran, the point the next round diffs from. -->

Comments: 0 read, 0 decision, 0 code, 0 contract

## 🔴 Blocking
<!-- Must be fixed before /b-ship. One task-list item per finding, each
     starting with the domain in parentheses, then file:line, e.g.
     `- [ ] (security) file:line: finding`. Tick to
     `- [x] (security) file:line: finding` once resolved: review-gate.sh
     only recognizes this exact checkbox form as done. The domain is the
     skill that raised the finding, and /b-learn attributes findings by it.
     The same form holds under 🟡 and 🟢, and the domain must be one the
     Skills header lists. review-gate.sh refuses any other form. -->

- [x] (requirement) knowledge-base/operations/commands.md:24: the output path line still says `none yet`, which `requirement.md:28` forbids on every line under a command heading. `requirement.md:34` keeps that phrase only in the production heading's prose and sets the command line to `command: none`, so a pass over that heading still finds `none yet` on the output path line and the acceptance criterion fails · fixed in round 2

## 🟡 Should fix
<!-- The user decides. Not a blocker. -->

- [x] (correctness) apps/backend/alembic/script.py.mako:11: a revision with no parent leaves a trailing space on the Revises line, so `ruff format --check` fails on that file and the `check:` line in `knowledge-base/operations/commands.md:37` fails with it. `down_revision` None renders as `Revises: ` with a space after the colon. A file generated from this template in an empty versions directory failed `ruff format --check` on that line. The next revision in this repo has parent `0001`, renders `Revises: 0001`, and passes the same check. · fixed in round 3

## 🟢 Suggestion
<!-- Optional. -->

## Standards not recorded
<!-- One line per page review-refs.sh prints for the domains in the Skills
     header, plus the /b-knowledge command that would fix it.
     review-gate.sh refuses a review that leaves one out. -->

- `domain/` (correctness), missing → `/b-knowledge domain`
- `modules/` (design), missing → `/b-knowledge modules`
