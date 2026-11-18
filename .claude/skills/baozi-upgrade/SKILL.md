---
name: baozi-upgrade
description: Upgrade this project's Baozi from the developer's Baozi checkout, after judging what changed, keeping the project's own files
disable-model-invocation: true
---

# `/baozi-upgrade`

Replaces this project's `.claude/` with the last commit in the developer's Baozi checkout. First it shows what changed and what the project's own files name, judges whether to upgrade now, and installs only on the user's yes. `upgrade.sh` keeps an edit to a file Baozi ships. It refuses where an upgrade would lose a file, which is a file of the project's own where Baozi now ships one.

## Steps

1. Run `sh .claude/scripts/upgrade.sh . --check`.
   - If it refuses because no checkout is recorded, ask the user for the path to their Baozi checkout. Run `sh .claude/scripts/upgrade.sh --source <path>`, then run the check again. Ask only this once. The path is kept in the developer layer for every later run.
   - On any other refusal, print it verbatim and stop.
2. Print the check output verbatim. If it says `Up to date.`, stop there.
3. If it lists `Edited here`, say in one line that the upgrade keeps each edit and installs every other file. Then read each `!` line.
   - `Baozi changed it too` means the kept copy lacks Baozi's change. The user merges it by hand from `--diff`.
   - `Baozi no longer ships it` means the file stays as one of the project's own. The user deletes it when the edit is no longer needed.
   - A change Baozi itself needs is feedback, through `/baozi-help`.
4. If it says `No checksums`, ask the user once whether any `~` line is an edit of their own. On a clear no, use `--unverified` in step 8. Otherwise stop, as in step 3.
5. If the `Source:` line names a branch other than `main`, or says `uncommitted changes not installed`, say so in one line. Only the checkout's last commit is installed. Do not ask again because of it.
6. Run `sh .claude/scripts/upgrade.sh . --diff` and `sh .claude/scripts/upgrade.sh . --impact`, each as its own call, and read both outputs whole.
   - `--diff` lists the commits since the installed one, then a unified diff of each changed and new file, each removed file, and each kept edit that Baozi also changed or no longer ships. When no installed commit is recorded, judge from the diff alone.
   - `--impact` lists each changed or removed file that a file of the project's own names, with the naming line. It reads `CLAUDE.md`, `knowledge-base/` without `tasks/`, and every file under `.claude/` that Baozi did not ship.
7. Write the judgment in the shape below, then ask whether to install, in the question format of `.claude/rules/autonomy.md`.
   - Group the files by the change they carry. Read the commit subjects for the reason, and the diff for what the change does. Never guess a change the diff does not show.
   - For each group, name what it touches in this project. Base it on `--impact` and on what the diff changes: a script's arguments or output, a step a command or skill runs, a setting key, a removed file. Write `Nothing here` when nothing touches it.
   - End with one verdict: upgrade now, upgrade after a named fix in the project's own files, or wait. The `➡️` line carries it.
8. On the yes, run `sh .claude/scripts/upgrade.sh .`, with `--unverified` only after step 4's no, and print its output verbatim. If it refuses, stop. When it lists kept edits, the output ends with the command that prints each one against the copy it started from. On any other answer, stop and change nothing.
9. Tell the user to start a new Claude Code session, so that the new `settings.json`, agents, and skills load.
10. End with `→ Next: /baozi-setup-knowledgebase`. It brings the existing knowledge-base pages in line with the new templates, after the user says yes.

## Rules

- Never pass `--yes` to `install.sh` yourself, and never edit `.claude/.baozi-files`, `.claude/.baozi-sums`, or `.claude/.baozi-commit`. A refusal means one of them sits where Baozi now ships a file, and the user decides what to rename.
- Never run `git pull`, `git switch`, or anything else in the checkout. Which version to install is the user's choice.
- A kept edit stays recorded, so every later upgrade keeps it until the user restores the file. `sh .claude/scripts/edited-diff.sh . [file]` prints each edit against the copy it started from, which it reads from the Baozi checkout and checks against `.claude/.baozi-sums`. `--upstream [file]` prints what Baozi changed in that file since then. It exits 1 with `not reachable` when the checkout has no matching copy.
- Never write inside `knowledge-base/`. A fix the judgment names in the project's own files is the user's to make, before or after the upgrade.

## Output shape

    Installed: 4.0.0
    Source:    4.1.0 · /home/me/baozi (main @ 1a2b3c4)
    Files:     3 changed, 1 new, 0 removed
      ~ scripts/base-worktree.sh
      ...

    | Change | Files | Touches here | Verdict |
    | --- | --- | --- | --- |
    | The base copy moves beside the project | scripts/base-worktree.sh | Nothing here | Safe |
    | /baozi-test reads a new key | skills/baozi-test/SKILL.md | knowledge-base/operations/commands.md:12 names the old step | Fix after |

    ❓ **Q1** - **Install Baozi 4.1.0**: ...

    ➡️ Upgrade now, then update knowledge-base/operations/commands.md:12.

    ✓ Baozi 4.1.0 installed in /home/me/project
    ✓ kept the project's own files:
      .claude/skills/<a skill of the project's own>
    ✓ kept the project's edits to files Baozi ships:
      .claude/skills/baozi-task/SKILL.md
      Carry an edit back to Baozi with the diff against the copy it started from:
        sh .claude/scripts/edited-diff.sh .

    Start a new session so the new settings, agents, and skills load.

    → Next: /baozi-setup-knowledgebase
