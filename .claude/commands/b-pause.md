---
name: b-pause
description: Stop a task at a safe boundary and write a note a new session can resume from
argument-hint: "[task-name]"
disable-model-invocation: true
---

# /b-pause [task-name]

Stops the named task, or the newest task that is not shipped or on hold, at a safe boundary. It moves what this session knows into the task folder and writes `resume.md`, so a session that never saw the conversation can pick the task up with `/b-resume`.

It commits nothing and pushes nothing. The working tree survives a restart, and `/b-publish` owns every commit of task work. Commits on a local `prototype/<slug>` branch are the one exception; the prototype playbook creates them in its temporary worktree and never pushes them.

## Steps

1. Refuse in these cases, and stop.
   - `sh .claude/scripts/batch-store.sh here .` exits 0. Say this is a batch worktree and point at `/b-batch stop`.
   - The user's last message told the session to keep going. Ask for an explicit pause instead.
2. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest entry from `sh .claude/scripts/task-list.sh .` that is not shipped, learned, or on hold. If there is none, say so and stop. A task that already has a `resume.md` is paused, so say so and point at `/b-resume`.
3. Reach a boundary. Finish the current breakdown item, or back its edits out and untick it in `progress.md`. Cancel any subagent still running for this task. Never push, open a PR, or commit.
4. Move the facts a later session needs into `progress.md`, when it exists. Write each failed approach under **Tried and failed**, each contradiction with the knowledge base under **Discoveries**, and each open question under **Blocked on**. They outlive the note, which `/b-resume` deletes.
5. Write the note. Copy `.claude/templates/task-lifecycle/resume.md` into the task folder, substituting `{{SLUG}}` and `{{DATE}}`, and fill every section from this session.
   - **State** names the branch from `git branch --show-current`, the last commit, every uncommitted path from `git status --short`, and whether the tree builds and the tests pass.
   - **Next action** holds the one command `sh .claude/scripts/task-list.sh .` names for the task before the note existed.
   - When the stop gate blocks once on a failing lint, record in **State** that the tree is broken, then stop again.
6. Report the note's path and its Next action. Offer `claude --bg --name <slug> -- "/b-resume <task-name>"` to start the next session in the background. A background session's gate question showed as `blocked` in `claude agents --json --all`, and its text was visible in `claude logs <id>`; `claude attach <id>` opens that session to answer. Name these commands so the user knows where a question will appear. Do not launch the background session on the user's behalf. End with `→ Next: /b-resume`, to run in the new session.

## Rules

- Never write a claim into the note that this session did not observe. A check that was not run goes under **Gotchas** as not run, not under **Verified**.
- Never leave a failed approach only in the note. It goes to `progress.md` first.
- Never write a token, a password, or personal data into `resume.md` or `progress.md`.
- Never write inside `.claude/`.
