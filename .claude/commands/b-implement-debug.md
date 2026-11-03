---
name: b-implement-debug
description: Diagnose a failing test as a wrong plan, a real bug, a wrong test, or a flaky test, and fix only that
argument-hint: "[task-name]"
---

# /b-implement-debug [task-name]

Resumes the named task, or the newest task whose `test-report.md` failed.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest entry from `sh .claude/scripts/task-list.sh .` whose next step is `/b-implement-debug`. If there is none, say so and point at `/b-test`.
2. Read `test-report.md`'s failures in full, the task's `plan.md` (breakdown, acceptance criteria) and `requirement.md`, and **Tried and failed** in `progress.md`. Do not try an approach listed there again unless something it depended on has changed.
3. Before proposing a hypothesis, run one fast, deterministic command that goes red on the exact symptom. Write the command and its actual failing output under `## Debug` in `progress.md`. When the reported test does not catch that symptom, read and follow `.claude/references/debug-loops.md` to build the command. Run it and record its red output. A description of a future command is not enough. If no loop can be built, list what was tried, ask for an environment, a redacted artifact, or leave to add instrumentation as the reference says, end with `→ Next: ask the user`, and stop.
4. Reduce that reproducer one element at a time to the smallest input and path that still fail. Keep it as the candidate regression test. Under `## Debug` in `progress.md`, list 3 to 5 falsifiable hypotheses, most likely first, with the observation that would disprove each. Show the ranked list to the user and continue without waiting. Test the hypotheses in rank order and record each command and result before a fix. Write the confirmed one as `Correct hypothesis: <cause> · Evidence: <command and result>`. Then decide which of the four applies, based on the evidence:
   - **The plan is wrong**. The breakdown asked for behaviour that contradicts the requirement, or the failure shows the plan's approach can't work.
   - **The code is wrong**. The plan is right, the implementation doesn't follow it.
   - **The test is wrong**. The code already matches the plan; the test's assertion or setup doesn't.
   - **The test is flaky**. The same test passes and fails on the same code.
5. If the plan is wrong: show the discrepancy between what the plan said and what the failure shows, fix nothing here, and end with `→ Next: /b-plan` (re-run versions the old plan rather than overwriting it).
6. If the test is wrong: recheck `plan.md` to confirm the code is the one that's right, then fix only the test, never the implementation it's testing. Note it under **Discoveries** in `progress.md`.
7. If the code is wrong: invoke the `systematic-debugging` skill (Skill tool). Find the root cause before changing anything. At a seam that exercises the real bug pattern, turn the minimized repro into a regression test and watch it fail before the fix. When no such seam exists, write that under **Discoveries** in `progress.md` and write no test at a shallower seam. Tag every temporary debug log with `[DEBUG-<hex>]`, so the stop check can find it. Remove each tagged log before `/b-test`. Fix it, then run `sh .claude/scripts/scope-check.sh . <task-name>`; on a non-zero exit, revert an out-of-scope non-test path, record it under **Scope changes**, and end with `→ Next: /b-plan`. When this is the only task being built, record any allowed test path under **Scope changes**. A fix that does not clear the failure goes under **Tried and failed** in `progress.md`, with why it failed, before the next attempt.
   - When **Tried and failed** already holds two fixes for the same failing test, write under it the one sentence both fixes assumed, the premise. Check that premise against the code with a command you can rerun, and record its output. A false premise sends the next fix another way. A true one means the cause is elsewhere, so go back to step 4. Never start a third fix on the same premise.
   - When the project has a verification skill, a skill whose name starts with `verify-` in its skills folder, also confirm the fix on the real surface. Invoke it (Skill tool), launch the app, drive the feature the failing test covers, and report the command and its output. A drive that still shows the bug is a fix that did not clear the failure. Without that skill, the test alone confirms the fix.
8. If the test may be flaky: rerun only the failing test 5 times without changing anything. If it fails every time, it is not flaky, so go back to step 4. If it passes and fails across the runs, use the Intermittent bugs section of `.claude/references/debug-loops.md` to raise and record its reproduction rate during diagnosis. Find the timing or ordering it depends on and fix it the way `.claude/skills/systematic-debugging/condition-based-waiting.md` describes. Never loosen the assertion, keep diagnostic stress or delays, add a sleep or a retry, or skip the test. Note it under **Discoveries** in `progress.md`.
9. End with `→ Next: /b-test`.

## Rules

- Run and record the red command before a hypothesis. Test 3 to 5 ranked hypotheses in order before fixing. Say which of the four diagnoses applies and why.
- Never edit `plan.md` directly. If it's wrong, stop and point at `/b-plan`.
- Resolve a build question from **Answered up front** in `plan.md`; decide and log a reversible detail; send a changed spec to `/b-plan` without asking here.
- Never write a token, a password, or personal data into `progress.md` or `test-report.md`.
- One fix at a time. Do not bundle a test fix with an implementation change.
- Each reversible execution decision taken without asking goes under **Decisions made without asking** in `progress.md`, as `.claude/rules/autonomy.md` defines it. Add the section to an older `progress.md` that lacks it.
- In a batch worktree, every question this command would put to the user goes to `sh .claude/scripts/batch-store.sh ask . "<the question>"` instead. When it exits 0, the batch report now carries the question. Stop there and leave the step unfinished. When it exits 1, this is not a batch run, so ask the user as the step says.
- Never write inside `.claude/`.

## Output shape

    Diagnosis: code is wrong. OrderService.cancel() doesn't check refund cap

    Root cause: refund amount read from the wrong field (see below)

    ✓ Fixed src/services/order.ts:42
    Scope: clean
    Live: cancel driven on the running app, refund shows 4200

    → Next: /b-test
