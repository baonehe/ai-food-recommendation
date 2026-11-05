# Progress on 2026-11-05-fastapi-app-title

> [!NOTE] In progress
> Created `2026-11-05` · Updated `2026-11-05` · Started at `17c87170c68056c01a48e2ac81c9b98b7716d864`

<!-- Status: In progress while any breakdown item is unticked · Complete once
     every one is. Set Updated each time an item is ticked. Started at is the
     commit /b-implement began from; scope-check.sh reads it, so never edit it. -->

## Breakdown
<!-- Copied from plan.md. Tick as each item is finished and verified. -->

- [x] 1. Add a test that reads `info.title` from `GET /openapi.json` and expects `AI Food Recommendation API`, and watch it fail.
- [x] 2. Pass `title="AI Food Recommendation API"` to `FastAPI()` in `apps/backend/app/main.py`, and watch the test pass.

## Scope changes
<!-- Every file added to the plan's scope after the fact, with the reason.
     An empty section here means the plan was accurate. -->

## Decisions made without asking
<!-- One line per reversible execution decision taken without asking: what
     was decided, why, and how to undo it. See .claude/rules/autonomy.md.
     /b-review reads this section, and /b-ship copies it into the summary. -->

- The fix playbook says to commit the failing test before the fix. No commit was made, because committing needs the user's request. The test was run and failed with `'FastAPI' == 'AI Food Recommendation API'` before the change to `main.py`. To record it now, commit `apps/backend/tests/test_app_title.py` and `apps/backend/app/main.py` as two commits.

## Tried and failed
<!-- Each approach that was tried and dropped, what it touched, and why it failed. Read this before trying a fix, so a resumed session does not
     try the same thing again. -->

## Discoveries
<!-- Anything found that contradicts the knowledge base, plus the
     /b-knowledge command that would fix it. Do not fix it inline. -->

## Noticed
<!-- Anything worth improving that this task's scope doesn't cover, such as an
     unused import, a messy error message elsewhere, or a missing test on
     code you didn't touch. List it, don't fix it here and don't stay
     silent about it either. -->

## Blocked on
<!-- Questions waiting on the user or the client. -->

- Resolved. final-check.sh had reported four stale `Updated` dates in files this task did not touch: `.claude/rules/autonomy.md`, `.claude/rules/components.md`, `.claude/rules/writing.md`, and `.claude/skills/bao-case-audit/catalog.md`. They came from commit `17c8717` (the baoOS upgrade), which the check counted because the base was `231dcc9`. The user set the base to `17c8717`, and final-check.sh now prints a clean result.
