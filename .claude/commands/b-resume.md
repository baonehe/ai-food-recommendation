---
name: b-resume
description: Pick up a paused task after checking its resume note against the working tree
argument-hint: "[task-name]"
disable-model-invocation: true
---

# /b-resume [task-name]

Picks up a task that `/b-pause` stopped. It reads the note and the task's artifacts, checks every claim in the note against the working tree, deletes the note, and runs the one command the note names. It redoes no finished work.

## Steps

1. Refuse when `sh .claude/scripts/batch-store.sh here .` exits 0. Say this is a batch worktree and point at `/b-batch resume`.
2. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest entry from `sh .claude/scripts/task-list.sh .` whose next step is `/b-resume`. If there is none, say so and stop.
3. Read the trail. Read `resume.md` first, then every other file in the task folder. Do not rebuild what they already record.
4. Check the note against the tree. The note is evidence, and a claim it makes about the tree is checked against the tree.
   - The branch from `git branch --show-current` must equal the one in **State**. When it differs, show both and ask which to use, then **stop** until the user answers.
   - The last commit from `git log -1 --format='%h %s'` and the paths from `git status --short` must match **State**. Report each difference. The tree is the truth, so continue with what it shows.
   - Rerun the one cheapest check **Verified** names. A failure goes in the report, and the task continues from the tree's real state.
5. Hand over. Delete `resume.md`, then read `.claude/commands/<name>.md` for the command under **Next action** and follow its steps for this task. A stale plan goes through the check that `/b-implement` already runs, so do not repeat it here.

## Rules

- Never rerun a check the note does not name, and never redo a step the artifacts show as done.
- Never delete the note before step 4 has finished.
- Never write inside `.claude/`.
