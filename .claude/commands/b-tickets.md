---
name: b-tickets
description: Split one oversized draft plan into approved, dependent tasks
argument-hint: "[task-name]"
disable-model-invocation: true
---

# /b-tickets [task-name]

Splits the oversized task that `/b-plan` names. The source requirement and its Draft plan remain the record of the whole request. Each slice gets its own Agreed requirement and Approved plan.

## Steps

1. Resolve the task from `$ARGUMENTS`, or use the newest `drafted` task from `sh .claude/scripts/task-list.sh .`. Read its `requirement.md`, Draft `plan.md`, and the `Max files per task` line in `CONVENTIONS.md`, using 15 when the line is blank. Count the paths from `sh .claude/scripts/plan-files.sh . <task-name>`. Stop and return to `/b-plan` when the count is within the limit.
2. Read the code and tests named by the Draft plan. Cut the work into vertical slices. Each slice must deliver behavior through its real entry point and pass its own tests. Put a prefactoring slice first when later slices need a safe seam or shared rename. Do not make horizontal tickets for a database layer, API layer, and UI layer of one behavior.
3. For a rename or structural change too wide to keep green in one slice, use these stages:
   1. Expand: add the new path and a temporary compatibility shim, with tests.
   2. Migrate: move callers in tested batches that each stay green.
   3. Contract: remove the old path and the shim.
4. Give every slice a slug, requirement, acceptance criteria, plan, file scope within the limit, test seams, and full-suite command. Add `Blocked by: <task-name>, <task-name>` below the requirement header for every prerequisite. Every edge must point to an earlier slice, and the graph must have no cycle. Independent slices have no `Blocked by:` line.
5. Create each child folder with `sh .claude/scripts/task-new.sh . <slug>`. Fill its `requirement.md` and copy and fill `.claude/templates/task-lifecycle/plan.md`. Keep every requirement and plan Draft. Show the whole breakdown in dependency order, including each slice's goal, acceptance criteria, files, tests, and `Blocked by` edges. Show that the source task will receive `On hold: split into <task names>` and that `/b-plane-sync-task` will run for every child when Plane is configured. Ask once: `Approve this granularity, these edges, every requirement and plan, and the listed Plane syncs: yes, or what would you change?`
6. Apply corrections across the set and ask the same one question again. On an explicit yes, mark every child requirement Agreed. Put the output of `sh .claude/scripts/plan-gate.sh --requirement-sum . <child>` in its plan header, mark every child plan Approved, and set their `Updated` dates to today. Run `sh .claude/scripts/requirement-gate.sh . <child>` and `sh .claude/scripts/plan-gate.sh . <child>` for every child. If any gate fails, return every child requirement and plan to Draft, print the failures, and stop with `→ Next: /b-tickets <task-name>`.
7. After every gate passes, add `On hold: split into <task names>` to the source requirement. Run the steps of `/b-plane-sync-task <child>` for each child in dependency order, blockers first. Each sync prints its report and writes without asking, and the yes in step 6 already covers those named syncs. When Plane is not configured or its tools are absent, keep the local tasks and report that none was synced.
8. Print the child tasks with their blockers. End with `→ Next: /b-batch start <children in dependency order> --dry-run`, or suggest `/b-implement <child>` for the first unblocked child when the user does not want a batch.

## Rules

- Only the user invokes this command.
- One approval covers the complete breakdown. Never approve a child that was not shown in that breakdown.
- Each child is independently testable and small enough for one fresh context.
- Do not assign a Plane parent until baoOS has measured `parent` against the live workspace.
- Never write inside `.claude/`.

## Output shape

    Split 2026-10-26-accounting-export into 3 approved tasks:
      2026-10-26-export-seam       ready
      2026-10-26-export-api        Blocked by: 2026-10-26-export-seam
      2026-10-26-export-ui         Blocked by: 2026-10-26-export-api

    Plane sync: 3 tasks synced

    → Next: /b-batch start 2026-10-26-export-seam 2026-10-26-export-api 2026-10-26-export-ui --dry-run
