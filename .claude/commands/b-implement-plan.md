---
name: b-implement-plan
description: Execute a freestanding multi-task plan file, one task at a time, ticking its own checkboxes as progress
argument-hint: "<plan-file>"
---

# `/b-implement-plan <plan-file>`

Executes the named plan file, a markdown document with `## Task N: ...` headings and `- [ ]` step checkboxes, the same shape this project's own `docs/plans/*.md` use. Distinct from `/b-implement`: this command has no knowledge-base task backing it and enforces no file scope mechanically. It drives whatever plan file it's pointed at.

## Steps

1. Read the whole plan file once, in full.
2. Review it critically: note any internal contradiction (two tasks that assume different things about the same file or interface) or gap (a step referencing something no earlier task created). If anything is found, present each finding beside the plan text it conflicts with and ask which governs before starting. If nothing is found, proceed without comment.
   - Then run `sh .claude/scripts/plan-age.sh <plan-file>`. On exit 4 or 3, the plan is 2 or more days old or has no readable date, so check it before the next pending task.
   - Confirm each fact in its Input table, and each path its pending tasks name, against the code.
   - Fix a fact drift in the plan, and log it under `## Decisions made during the run`, adding that section at the end of the plan file when it has none.
   - Stop and ask when the drift changes what a task should do.
   - Set the plan's `Updated` to today.
3. Run `sh .claude/scripts/plan-progress.sh --next <plan-file>`.
   - Empty output: every task is done. Skip to step 7.
   - Otherwise: read that task's `**Files:**` and steps in full.
4. For each unticked step in the task, in order: a. Follow the step exactly as written. b. If the step names a verification (a command to run, an expected result), run it. If it fails, retry once. If it fails a second time, **stop** and report the failure. Do not guess a fix and do not continue past it. c. If the step or its expected result is unclear, **stop** and ask rather than guessing. d. Tick the step's checkbox in the plan file.
5. When every step in the task is ticked, compare what was actually touched against the task's declared `**Files:**` list. Anything outside it: say so and ask whether to add it to the list or revert it. This is the same discipline `/b-implement`'s scope-check enforces mechanically, done here by attention rather than a script.
6. Return to step 3 for the next pending task.
7. Once `plan-progress.sh --next` reports nothing pending, run the plan's own Checkpoint commands, if it has one. If the Checkpoint fails, report it and **stop**. The plan is not done, so it gets no Outcome.
8. Append `## Outcome` at the end of the plan file, or rewrite the one already there:
   - one line with the Checkpoint result and today's date, or a line saying the plan has no Checkpoint
   - what was delivered, and anything that differs from what the plan said, in a few sentences
   - a `### Caveats` heading, then one list item per thing left open: a test not written, a verification the user agreed to skip, a known limitation, a follow-up the plan did not cover. Write `None.` when there is none
   - no caveat for a section the plan runs after its Outcome, such as a merge and push. Git shows whether it ran, and a caveat about it is false once it does
9. If a `plans.yml` beside the plan file lists it, run `sh .claude/scripts/plans-status.sh --write <that plans.yml>`. A listed caveat stamps the plan `Complete with caveats` instead of `Complete`. Report the plan's status line.

This command does not merge, push, or otherwise decide integration. That decision, and whatever command makes it, belongs to the project.

## Rules

- Never invent a task or a step that isn't written in the plan.
- Never tick a checkbox without running its stated verification, when it has one.
- A plan-text conflict or a repeated verification failure is surfaced to the human, never silently resolved either way.
- A plan is not "done" until its own Checkpoint (if it has one) passes.
- Never leave a caveat out to make a plan read Complete. A caveat nobody wrote down is lost the day the plan is closed.
- Never write inside `.claude/`.

## Output shape

    Task 2: Enforce the scope

    ✓ Step 1: Write the failing test
    ✓ Step 2: Run it to verify it fails
    ✓ Step 3: Write `scope-check.sh`
    ⏸ Step 4: Run the tests to verify they pass

    → Next: continue Task 2, step 4

When the plan finishes:

    ✓ Checkpoint passed
    ✓ Outcome written, 1 caveat: the retry path has no load test yet

    Status: **Complete with caveats** (4/4 task)
