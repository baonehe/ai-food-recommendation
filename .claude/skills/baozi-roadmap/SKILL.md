---
name: baozi-roadmap
description: Map a goal larger than one session and open tasks for its unknown decisions. Not for splitting a draft plan, which is /baozi-split-plan
argument-hint: "<goal>"
---

# /baozi-roadmap `<goal>`

Keeps a map in `knowledge-base/maps/<slug>.md` for a goal larger than one session. The map stays in this project and writes nothing to Plane.

## Steps

1. Turn `$ARGUMENTS` into a short slug. With no goal, ask what destination the work should reach. Search `knowledge-base/maps/` for an existing map with this goal and read it before writing.
2. Read `SCOPE.md`, related decisions, the task list from `sh .claude/scripts/task-list.sh .`, and any task folders the map links. On a rerun, mark a linked task shipped only when its `summary.md` exists; carry its dated decision into `## Decided` and leave unfinished tasks visible.
3. Chart the open decisions before creating a new map. When none remains, write no map and propose `/baozi-task` for the goal. Otherwise classify each entry as decided, still unknown, not yet specified, out of scope, answerable only by the user, or manual work the user must finish.
4. Write or update `knowledge-base/maps/<slug>.md` with `## Destination`, `## Decided` (dated decisions and task links), `## Still unknown` (each sharp open decision and its task or next action), `## Not yet specified` (questions not yet sharp enough to become a task), and `## Out of scope`. State what completion of the destination would prove. Preserve earlier decisions unless the user explicitly changes them. Move an entry from Not yet specified to Still unknown once it can be phrased as a decision.
5. Route each Still unknown entry without a linked task.
   - For a question only the user can answer, ask in rounds in this session. Once answered, record the answer and date under Decided. Open no task.
   - For manual work the user must do first, write a checklist under the entry. Once the user confirms it is complete, record that result and date under Decided. Open no task.
   - For any other sharp open decision, propose one small `investigation` or `prototype` task through `/baozi-task` and its normal approval gate. Link the new task from Still unknown. Put `Blocked by: <task-name>` in the requirement of every later task that needs its answer, before that task's plan is approved. Create no dependent task whose question is still undefined.
6. Propose the next unblocked task, user question, manual checklist, or decision to sharpen, with its reason. A rerun of this command updates the map first, then proposes the next slice.

## Rules

- Do not merge a branch or bypass `/baozi-task` approvals.
- Keep facts, decisions, and unknowns separate. A guess does not become a decided fact.
- Do not erase a rejected option; link the recorded decision that rejected it.
