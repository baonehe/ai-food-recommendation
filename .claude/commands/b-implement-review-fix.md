---
name: b-implement-review-fix
description: Fix a task's code against /b-review's open 🔴 findings
argument-hint: "[task-name]"
---

# /b-implement-review-fix [task-name]

Resumes the named task, or the newest task whose `review.md` has open 🔴 findings.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest entry from `sh .claude/scripts/task-list.sh .` whose next step is `/b-implement-review-fix`. If there is none, say so and point at `/b-review`.
2. Read the Round in `review.md`'s header. If the Round is 3 or more, stop before fixing anything. List the open 🔴 findings, say that three review rounds have not cleared them, and ask the user whether to fix again, accept a finding as a false positive, or go back to `/b-plan`. Continue only on the user's explicit call to fix again.
3. Invoke the `receiving-code-review` skill (Skill tool).
4. For each open 🔴 finding in `review.md`, in order: a. Verify the finding is real against the actual code. Do not implement it on trust. b. If real: fix it, matching the `file:line` named. Run `sh .claude/scripts/scope-check.sh . <task-name>`; on a non-zero exit, revert an out-of-scope non-test path, record it under **Scope changes** in `progress.md`, and end with `→ Next: /b-plan`. Record an allowed test path under **Scope changes**. Tick the finding: `- [x] (domain) file:line: finding`. c. If not real and the code proves it impossible, tick it with the evidence: `- [x] (domain) file:line: finding · false positive: <reason>`, and note it under **Discoveries** in `progress.md`. `/b-learn` leaves a false positive out of its domain's count, and `review-gate.sh` refuses the marker with no reason. If uncertain, leave it unticked and report why. Do not tick a finding you didn't fix or refute with evidence.
5. Run `sh .claude/scripts/review-html.sh . <task-name>` so the review page shows the ticks. A non-zero exit goes into the report and does not stop this command.
6. When every 🔴 finding is ticked or explicitly left to the user, end with `→ Next: /b-test`.

## Rules

- Never tick a finding without fixing it or proving from the code that it is a false positive.
- One finding at a time. Do not batch.
- Never touch a 🟡 or 🟢 finding here. Those are the user's call, not a blocker.
- Never edit `review.md`'s grading (🔴/🟡/🟢). Edit only the checkbox on what you fixed or refuted, and the false-positive marker with its evidence.
- Each reversible execution decision taken without asking goes under **Decisions made without asking** in `progress.md`, as `.claude/rules/autonomy.md` defines it. Add the section to an older `progress.md` that lacks it.
- In a batch worktree, every question this command would put to the user goes to `sh .claude/scripts/batch-store.sh ask . "<the question>"` instead. When it exits 0, the batch report now carries the question. Stop there and leave the step unfinished. When it exits 1, this is not a batch run, so ask the user as the step says.
- Never write inside `.claude/`.

## Output shape

    ✓ (security) src/api/order/cancel.ts:42: added authorization check
    ⏸ (data) migrations/20260731.sql:8: asked user: rollback needed or not?
    ✗ (security) src/api/order/log.ts:9: false positive: the value is a request id, not a token

    Scope: clean

    → Next: /b-test
