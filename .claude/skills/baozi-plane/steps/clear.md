# /baozi-plane clear [ticket]

Deletes a finished ticket: its child issues and the ticket on Plane, and the task folder of each child here.

Never propose this step, and never name it in a `→ Next:` line. Run it only when the user asks in their own words to delete this ticket.

## Steps

1. Resolve the ticket with `workitem retrieve_by_identifier`, then list its project with `workitem list`, `fields` set to `id,name,sequence_id,parent`, following `next_cursor`. Its children are the items whose `parent` is the ticket's `id`.
2. For each child, find its task in `knowledge-base/tasks/` by the line `Source: <issue identifier>` in `requirement.md`. A child is done when `sh .claude/scripts/task-list.sh .` shows its task as `learned` and the task's `summary.md` status is Merged.
3. When any child has no task or is not done, list those children with the reason, and stop. Delete nothing.
4. List everything the step deletes: each task folder, each child's identifier, and the ticket's identifier. Say that a Plane delete cannot be undone, and that the task folders stay in git history. Ask once before the first delete.
5. On the yes, run `workitem delete` for each child, then for the ticket. Read back with `workitem retrieve_by_identifier` for each one, and report any that still exists.
6. Delete each listed task folder, then run `sh .claude/scripts/task-dashboard.sh .`.
7. Report what was deleted, and that the local deletions are not committed yet.

## Rules

- Delete only what step 4 listed.
- Never delete a branch, a merge request, or a work item outside the ticket.
