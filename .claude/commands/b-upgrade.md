---
name: b-upgrade
description: Upgrade this project's baoOS from the developer's baoOS checkout, keeping the project's own files
disable-model-invocation: true
---

# `/b-upgrade`

Replaces this project's `.claude/` with the last commit in the developer's baoOS checkout. Typing the command is the approval. `upgrade.sh` refuses on its own where an upgrade would lose a file: a file of the project's own where baoOS now ships one, or an edit the project made to a file baoOS ships.

## Steps

1. Run `sh .claude/scripts/upgrade.sh . --check`.
   - If it refuses because no checkout is recorded, ask the user for the path to their baoOS checkout. Run `sh .claude/scripts/upgrade.sh --source <path>`, then run the check again. Ask only this once. The path is kept in the developer layer for every later run.
   - On any other refusal, print it verbatim and stop.
2. Print the check output verbatim. If it says `Up to date.`, stop there.
3. If it lists `Edited here`, stop. Those edits would be lost, and `upgrade.sh` refuses until each one moves out. Say where each belongs: a project fact or rule in `knowledge-base/`, a permission or hook in `.claude/settings.local.json`, a command, skill, or agent in a new file of the project's own. A change baoOS itself needs is feedback, through `/b-help`.
4. If it says `No checksums`, ask the user once whether any `~` line is an edit of their own. On a clear no, use `--unverified` in step 6. Otherwise stop, as in step 3.
5. If the `Source:` line names a branch other than `main`, or says `uncommitted changes not installed`, say so in one line. Only the checkout's last commit is installed. Do not ask again because of it.
6. Run `sh .claude/scripts/upgrade.sh .`, with `--unverified` only after step 4's no, and print its output verbatim. If it refuses, stop.
7. Tell the user to start a new Claude Code session, so that the new `settings.json`, agents, and skills load.
8. End with `→ Next: /b-onboard`. It brings the existing knowledge-base pages in line with the new templates, after the user says yes.

## Rules

- Never pass `--yes` to `install.sh` yourself, and never edit `.claude/.baoos-files` or `.claude/.baoos-sums`. Never pass `--unverified` without the user's no in step 4. `upgrade.sh` already keeps the project's own files. A refusal means one of them sits where baoOS now ships a file, and the user decides what to rename.
- Never run `git pull`, `git switch`, or anything else in the checkout. Which version to install is the user's choice.
- Never write inside `knowledge-base/`.

## Output shape

    Installed: 4.0.0
    Source:    4.1.0 · /home/me/baoos (main @ 1a2b3c4)
    Files:     3 changed, 1 new, 0 removed
      ~ commands/b-knowledge.md
      ...

    ✓ baoOS 4.1.0 installed in /home/me/project
    ✓ kept the project's own files:
      .claude/skills/<a skill of the project's own>

    Start a new session so the new settings, agents, and skills load.

    → Next: /b-onboard
