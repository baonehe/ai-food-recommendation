---
name: baozi-split-plan
description: Split one draft plan the user wants smaller into approved, dependent tasks. Not for a goal with open decisions, which is /baozi-roadmap
argument-hint: "[task-name]"
---

# /baozi-split-plan [task-name]

Splits a task the user chooses to break up. No file count triggers it. The source requirement and its Draft plan remain the record of the whole request. Each slice gets its own Agreed requirement and Approved plan.

## Steps

1. Resolve the task from `$ARGUMENTS`, or use the name `sh .claude/scripts/task-list.sh . --newest drafted` prints. Read its `requirement.md` and Draft `plan.md`.
2. Read the code and tests named by the Draft plan. Cut the work into vertical slices. Each slice must deliver behavior through its real entry point and pass its own tests. Put a prefactoring slice first when later slices need a safe seam or shared rename. Do not make horizontal tickets for a database layer, API layer, and UI layer of one behavior.
3. For a rename or structural change too wide to keep green in one slice, use these stages:
   1. Expand: add the new path and a temporary compatibility shim, with tests.
   2. Migrate: move callers in tested batches that each stay green.
   3. Contract: remove the old path and the shim.
4. Give every slice a slug, requirement, acceptance criteria, plan, file scope, test seams, and full-suite command. Add `Blocked by: <task-name>, <task-name>` below the requirement header for every prerequisite. Every edge must point to an earlier slice, and the graph must have no cycle. Independent slices have no `Blocked by:` line.
5. Create each child folder with `sh .claude/scripts/task-new.sh . <slug>`. Fill its `requirement.md`, then run `sh .claude/scripts/task-doc.sh --keep RISK --keep REQUIREMENT . <task-name> plan` for that child and fill its plan. Keep every requirement and plan Draft. Show the whole breakdown in dependency order, including each slice's goal, acceptance criteria, files, tests, and `Blocked by` edges. Show that the source task will receive `On hold: split into <task names>` and that `/baozi-plane sync` will run for every child when Plane is configured. Ask once: `Approve this granularity, these edges, every requirement and plan, and the listed Plane syncs: yes, or what would you change?`
6. Apply corrections across the set and ask the same one question again. On an explicit yes, run `sh .claude/scripts/task-approve.sh both . <child>...` with every child. On exit 1, every child requirement and plan stays Draft. Print the failures and stop with `→ Next: /baozi-split-plan <task-name>`.
7. After every gate passes, run `sh .claude/scripts/task-split.sh . <task-name> <child> <child>...` with every child in dependency order. It writes `On hold: split into <task names>` to the source requirement. If it fails, print its output and stop. Run the steps of `/baozi-plane sync <child>` for each child in dependency order, blockers first. Each sync prints its report and writes without asking, and the yes in step 6 already covers those named syncs. When Plane is not configured or its tools are absent, keep the local tasks and report that none was synced.
8. Print the child tasks with their blockers. End with `→ Next: ask baozi-conductor to run <children in dependency order>`, or suggest `/baozi-implement <child>` for the first unblocked child when the user does not want the assistant to conduct them.

## Rules

- Run it only when the user asks for it, by name or in their own words.
- One approval covers the complete breakdown. Never approve a child that was not shown in that breakdown.
- Each child is independently testable and small enough for one fresh context.
- Do not assign a Plane parent until Baozi has measured `parent` against the live workspace.

## Output shape

    Split 2026-10-26-accounting-export into 3 approved tasks:
      2026-10-26-export-seam       ready
      2026-10-26-export-api        Blocked by: 2026-10-26-export-seam
      2026-10-26-export-ui         Blocked by: 2026-10-26-export-api

    Plane sync: 3 tasks synced

    → Next: ask baozi-conductor to run 2026-10-26-export-seam 2026-10-26-export-api 2026-10-26-export-ui
