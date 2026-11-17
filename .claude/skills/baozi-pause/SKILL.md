---
name: baozi-pause
description: Stop a task at a safe boundary and write a note a new session can resume from, or, with resume, pick a paused task up after checking its note against the working tree
argument-hint: "[resume] [task-name]"
---

# /baozi-pause [resume] [task-name]

`/baozi-pause [task-name]` stops one task at a safe boundary. It moves what this session knows into the task folder and writes `resume.md`, so a session that never saw the conversation can pick the task up with `/baozi-pause resume`.

`/baozi-pause resume [task-name]` picks up a task that `/baozi-pause` stopped. It reads the note and the task's artifacts, checks every claim in the note against the working tree, deletes the note, and runs the one command the note names.

Neither commits, pushes, or opens a PR. The working tree survives a restart. `/baozi-open-mr` owns every commit of task work, and its Rules section names the exceptions.

When the first word of `$ARGUMENTS` is `resume`, follow Resume with the rest as the task name. Otherwise follow Pause with `$ARGUMENTS` as the task name.

## Pause

1. Refuse and stop when the user's last message told the session to keep going. Ask for an explicit pause instead.
2. Resolve the task: the task name if given, otherwise the name `sh .claude/scripts/task-list.sh . --newest-not shipped,learned,on-hold` prints. If it exits 1, say so and stop. A task that already has a `resume.md` is paused, so say so and point at `/baozi-pause resume`.
3. Reach a boundary. Finish the current breakdown item, or back its edits out and untick it in `progress.md`. Cancel any subagent still running for this task.
4. Move the facts a later session needs into `progress.md`, when it exists. Write each failed approach under **Tried and failed**, each contradiction with the knowledge base under **Discoveries**, and each open question under **Blocked on**. They outlive the note, which Resume deletes.
5. Write the note. Run `sh .claude/scripts/task-doc.sh . <task-name> resume` and fill every section from this session.
   - **State** names the branch from `git branch --show-current`, the last commit, every uncommitted path from `git status --short`, and whether the tree builds and the tests pass.
   - **Next action** holds the one command `sh .claude/scripts/task-list.sh .` names for the task before the note existed.
   - When the stop gate blocks once on a failing lint, record in **State** that the tree is broken, then stop again.
6. Report the note's path and its Next action. Offer `claude --bg --name <slug> -- "/baozi-pause resume <task-name>"` to start the next session in the background. Tell the user where a gate question from that session appears: as `blocked` in `claude agents --json --all`, with its text in `claude logs <id>`. `claude attach <id>` opens the session to answer it. Do not launch the background session on the user's behalf. End with `→ Next: /baozi-pause resume`, to run in the new session.

## Resume

1. Resolve the task: the task name if given, otherwise the name `sh .claude/scripts/task-list.sh . --next "/baozi-pause resume"` prints. If it exits 1, say so and stop.
2. Read the trail. Read `resume.md` first, then every other file in the task folder. Do not rebuild what they already record.
3. Check the note against the tree. The note is evidence, and a claim it makes about the tree is checked against the tree.
   - The branch from `git branch --show-current` must equal the one in **State**. When it differs, show both and ask which to use, then **stop** until the user answers.
   - The last commit from `git log -1 --format='%h %s'` and the paths from `git status --short` must match **State**. Report each difference. The tree is the truth, so continue with what it shows.
   - Rerun the one cheapest check **Verified** names. A failure goes in the report, and the task continues from the tree's real state.
4. Hand over. Delete `resume.md`, then read the file of the command under **Next action**, `.claude/skills/<name>/SKILL.md`, and follow its steps for this task. When **Next action** names a command in the left column of Renamed commands, use the command beside it.

## Renamed commands

A note written before these commands were renamed may name a command by its old name.

| Old name | Current name |
| --- | --- |
| `/baozi-ship` | `/baozi-handover` |
| `/baozi-publish` | `/baozi-open-mr` |
| `/baozi-tickets` | `/baozi-split-plan` |
| `/baozi-map` | `/baozi-roadmap` |
| `/baozi-implement-debug` | `/baozi-debug` |
| `/baozi-implement-review-fix` | `/baozi-fix-review` |
| `/baozi-implement-plan` | `/baozi-run-plan` |
| `/baozi-verify` | `/baozi-verify-features` |
| `/baozi-quick` | `/baozi-quick-change` |

## Rules

- Never write a claim into the note that this session did not observe. A check that was not run goes under **Gotchas** as not run, not under **Verified**.
- Never write a token, a password, or personal data into `resume.md` or `progress.md`.
- On resume, never rerun a check the note does not name, and never redo a step the artifacts show as done.
- Never delete the note before Resume step 3 has finished.
