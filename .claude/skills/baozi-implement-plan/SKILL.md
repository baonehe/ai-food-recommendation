---
name: baozi-implement-plan
description: Execute a freestanding multi-task plan file, one task at a time, ticking its own checkboxes as progress
argument-hint: "<plan-file>"
---

# `/baozi-implement-plan <plan-file>`

Executes a Markdown plan file with `## Task N: ...` headings and `- [ ]` step checkboxes. Unlike `/baozi-implement`, no knowledge-base task backs it and no script enforces its file scope.

## Steps

1. Read the whole plan file once, in full.
2. Look for a contradiction, such as two tasks that assume different things about one file or interface, and for a gap, such as a step that uses something no earlier task created. Show each beside the plan text it conflicts with and ask which governs before starting. With none, go on without comment.
3. Run `sh .claude/scripts/plan-progress.sh --next <plan-file>`.
   - Empty output: every task is done. Skip to step 7.
   - Otherwise: read that task's `**Files:**` and steps in full.
4. For each unticked step in the task, in order:
   - Follow it exactly as written.
   - Run the verification it names, such as a command and its expected result. On a failure, retry once. On a second failure, **stop** and report it. Do not guess a fix.
   - When the step or its expected result is unclear, **stop** and ask.
   - Tick its checkbox in the plan file. Never tick a step whose verification has not passed.
5. When every step in the task is ticked, compare the files touched with the task's `**Files:**` list. For each file outside it, ask whether to add it to the list or revert it.
6. Return to step 3 for the next pending task.
7. Once `plan-progress.sh --next` reports nothing pending, run the plan's own Checkpoint commands, if it has one. If the Checkpoint fails, report it and **stop**. The plan is not done, so it gets no Outcome.
8. Append `## Outcome` at the end of the plan file, or rewrite the one already there:
   - one line with the Checkpoint result and today's date, or a line saying the plan has no Checkpoint
   - what was delivered, and anything that differs from what the plan said, in a few sentences
   - a `### Caveats` heading, then one list item per thing left open: a test not written, a verification the user agreed to skip, a known limitation, a follow-up the plan did not cover. Write `None.` when there is none
   - no caveat for a section the plan runs after its Outcome, such as a merge and push. Git shows whether it ran, and a caveat about it is false once it does
9. If a `plans.yml` beside the plan file lists it, run `sh .claude/scripts/plans-status.sh --write <that plans.yml>`. A listed caveat stamps the plan `Complete with caveats` instead of `Complete`. Report the plan's status line.

## Rules

- Never invent a task or a step that isn't written in the plan.
- Never merge or push. Integration belongs to the project.
- Never leave a caveat out to make a plan read Complete. A caveat nobody wrote down is lost the day the plan is closed.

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
