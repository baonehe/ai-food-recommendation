---
name: baozi-implement-review-fix
description: Fix a task's code against /baozi-review's open 🔴 findings, or handle reviewer and chat feedback in feedback mode. Use when the user pastes or forwards reviewer feedback on code, or asks to handle the comments on a pull request or merge request.
argument-hint: "[feedback] [task-name]"
---

# /baozi-implement-review-fix [feedback] [task-name]

When the first word of `$ARGUMENTS` is `feedback`, read `steps/feedback.md` in full and follow it with the rest of `$ARGUMENTS` as its argument. Otherwise follow the steps below unchanged.

Resumes the named task, or the newest task whose `review.md` has open 🔴 findings.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-implement-review-fix` prints. If it exits 1, say so and point at `/baozi-review`.
2. Read the Round in `review.md`'s header. At Round 3 or more, stop before fixing anything: list the open 🔴 findings, say three rounds have not cleared them, and ask whether to fix again, accept a finding as a false positive, or go back to `/baozi-plan`. Continue only on the user's explicit call to fix again.
3. Follow `receiving-code-review.md` in `.claude/skills/baozi-implement-review-fix/`. Its Handling unclear feedback section does not apply here. Step 4 leaves an unclear finding unticked and goes on to the next, because each 🔴 names its own `file:line`.
4. For each open 🔴 finding in `review.md`, in order, verify it against the actual code and classify it as `receiving-code-review.md` does before acting on it:
   - **Contract misread.** Leave it unticked, name the unclear line in `requirement.md` or `plan.md`, and end with `→ Next: /baozi-plan` once the other findings are handled.
   - **Valid and actionable.** Fix it at the named `file:line`. Run `sh .claude/scripts/scope-check.sh . <task-name>`, and handle each path it reports as `.claude/references/scope-check.md` says. Run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> fixed`. Add `--text "<fragment>"` before `fixed` when two findings share the line.
   - **Valid trade-off.** Leave it unticked and ask the user whether to fix it or accept it.
   - **Noise, and the code proves the failure impossible.** Run `sh .claude/scripts/review-tick.sh . <task-name> <file:line> fp "<reason>"` with the evidence as the reason. Add `--text "<fragment>"` before `fp` when two findings share the line. Note it under **Discoveries** in `progress.md`. `/baozi-learn` leaves a false positive out of its domain's count, and `review-gate.sh` refuses the marker without a reason.
   - **Uncertain, or noise the code cannot prove.** Leave it unticked and report why.
5. Run `sh .claude/scripts/review-html.sh . <task-name>` so the review page shows the ticks. A non-zero exit goes into the report and does not stop the command.
6. When every 🔴 finding is ticked or left to the user and none is a contract misread, end with `→ Next: /baozi-test`.

## Rules

- Never tick a finding you did not fix or refute from the code.
- One finding at a time.
- Never touch a 🟡 or 🟢 finding, which is the user's call and not a blocker.
- Never change a grade in `review.md`. Edit only the checkbox and its marker, `· fixed in round <n>` or `· false positive: <reason>`, and leave a `· raised in round <k>` marker as it is.

## Output shape

    ✓ (security) src/api/order/cancel.ts:42: added authorization check · fixed in round 1
    ⏸ (data) migrations/20260731.sql:8: asked user: rollback needed or not?
    ✗ (security) src/api/order/log.ts:9: false positive: the value is a request id, not a token

    Scope: clean

    → Next: /baozi-test
