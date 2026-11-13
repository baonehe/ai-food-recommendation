---
name: baozi-implement-debug
description: Diagnose a failing test as a wrong plan, a real bug, a wrong test, or a flaky test, and fix only that
argument-hint: "[task-name]"
---

# /baozi-implement-debug [task-name]

Resumes the named task, or the newest task whose `test-report.md` failed.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-implement-debug` prints. If it exits 1, say so and point at `/baozi-test`.
2. Read the failures in `test-report.md` in full, the breakdown and acceptance criteria in `plan.md` and `requirement.md`, and **Tried and failed** in `progress.md`. Never retry an approach listed there unless something it depended on changed.
3. **Make it go red first.** Before any hypothesis, run one fast, deterministic command that fails on the exact symptom, and write the command and its actual failing output under `## Debug` in `progress.md`. When the reported test does not catch the symptom, build the command by following `debug-loops.md` in `.claude/skills/baozi-implement-debug/`, and run it. A description of a future command is not enough. If no loop can be built, follow its No loop section and stop.
4. **Narrow it.** Reduce the reproducer one element at a time to the smallest input and path that still fail, and keep it as the candidate regression test. Under `## Debug`, list 3 to 5 falsifiable hypotheses, most likely first, each with the observation that would disprove it. Show the list and continue without waiting. Test them in rank order, recording each command and result, and write the confirmed one as `Correct hypothesis: <cause> · Evidence: <command and result>`. Then decide from the evidence which applies:
   - **The plan is wrong**. The breakdown asks for behaviour that contradicts the requirement, or the failure shows the approach can't work.
   - **The code is wrong**. The plan is right and the implementation does not follow it.
   - **The test is wrong**. The code matches the plan, and the test's assertion or setup does not.
   - **The test is flaky**. The same test passes and fails on the same code.
5. **Plan wrong.** Show where the plan and the failure disagree, fix nothing, and end with `→ Next: /baozi-plan`, which versions the old plan.
6. **Test wrong.** Recheck `plan.md` to confirm the code is right, then fix only the test, never the code it tests. Note it under **Discoveries** in `progress.md`.
7. **Code wrong.** Step 4 already confirmed the cause. Invoke the `systematic-debugging` skill (Skill tool) for its Phase 4 only, and stop on the fix limit below instead of that skill's three-fix rule.
   - At a seam that exercises the real bug pattern, turn the minimized repro into a regression test and prove it red before the fix, as **Verify RED** in `.claude/skills/test-driven-development/SKILL.md` says. With no such seam, say so under **Discoveries** and write no test at a shallower seam.
   - Tag every temporary debug log with `[DEBUG-<hex>]` so the stop check finds it, and remove each before `/baozi-test`.
   - After the fix, run `sh .claude/scripts/scope-check.sh . <task-name>`, and handle each path it reports as `.claude/references/scope-check.md` says.
   - A fix that does not clear the failure goes under **Tried and failed** with why, before the next attempt. When it already holds two fixes for the same test, write the one-sentence premise both assumed, and check it against the code with a command you can rerun, recording the output. A false premise sends the next fix another way; a true one means the cause is elsewhere, so go back to step 4. Never start a third fix on the same premise.
   - When the project has a `verify-` skill, also confirm the fix on the real surface. Invoke it (Skill tool), drive the feature the failing test covers as the first two bullets of step 8 in `.claude/skills/baozi-test/SKILL.md` say, and report the command and its output. A drive that still shows the bug means the fix did not clear the failure. Without that skill, the test alone confirms the fix.
8. **Test flaky.** Rerun only the failing test 5 times without changing anything. If it fails every time, it is not flaky: go back to step 4. Otherwise raise and record its reproduction rate with the Intermittent bugs section of `debug-loops.md` in `.claude/skills/baozi-implement-debug/`, find the timing or ordering it depends on, and fix that as `.claude/skills/systematic-debugging/condition-based-waiting.md` describes. Never loosen the assertion, keep diagnostic stress or delays, add a sleep or a retry, or skip the test. Note it under **Discoveries**.
9. End with `→ Next: /baozi-test`.

## Rules

- Say which of the four diagnoses applies and why.
- Never edit `plan.md`. When it is wrong, stop and point at `/baozi-plan`.
- One fix at a time. Never bundle a test fix with an implementation change.
- Resolve a build question from **Answered up front** in `plan.md`, decide and log a reversible detail, and send a changed spec to `/baozi-plan` without asking here.
- Never write a token, a password, or personal data into `progress.md` or `test-report.md`.

## Output shape

    Diagnosis: code is wrong. OrderService.cancel() doesn't check refund cap

    Root cause: refund amount read from the wrong field (see below)

    ✓ Fixed src/services/order.ts:42
    Scope: clean
    Live: cancel driven on the running app, refund shows 4200

    → Next: /baozi-test
