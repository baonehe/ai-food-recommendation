---
name: baozi-quick-change
description: Make a small text, style, or position change, test it, review the diff, then commit and push
argument-hint: "\"what to change\""
---

# /baozi-quick-change "what to change"

The quick lane from `.claude/playbooks/quick.md`, for a change too small for the full chain. It writes no requirement and no plan, and ends in one `summary.md` and one commit, pushed once the user approves the push prompt. `quick-gate.sh` moves a change that outgrows the lane to the `fix` chain.

## Steps

1. Read `$ARGUMENTS` and the Use when section of `.claude/playbooks/quick.md`. When the request touches logic, an API, data, or a test's expectation, say whether it is `fix` or `feature` and why, end with `→ Next: /baozi-task "<request>"`, and **stop**. Otherwise name the files to change and a short slug, 2 to 4 words in kebab-case, and take one explicit yes for the kind `quick`, the files, and the slug. "Ok" and silence do not count.
2. Make the change, in the named files only.
3. Run `sh .claude/scripts/quick-gate.sh .`.
   - Exit 1: print its output verbatim and **stop**, leaving the change in the working tree. The task moves to `hotfix` when urgent, otherwise to `fix`: end with `→ Next: /baozi-hotfix "<request>"` or `→ Next: /baozi-task "<request>"`.
   - Exit 2: print its output and stop.

   The gate ignores a test file the change adds, so it answers the same before and after step 4. An edited existing test file counts like any other path.
4. **Test the change.** Write a test that checks it. Set the change aside with `git stash push -- <files from step 1>`, run the test and record that it fails, run `git stash pop`, and record that it passes. For a change already made, this sequence is the **Verify RED** and **Verify GREEN** proof of `.claude/skills/test-driven-development/SKILL.md`. Then run the test command from `knowledge-base/operations/commands.md`. A visual change no test can see gets a before and after screenshot, taken the same way. A failed run goes back to step 2.
5. **Review the diff.** Dispatch the `baozi-reviewer` agent (Agent tool), so a context that did not write the change reviews it. Follow `.claude/references/role-tab.md` first, with `quick-<slug>` as the task, so a reviewer tab gets the request in place of the Agent tool. Give it `git diff HEAD`, every untracked file the change added, the request, and the path `.claude/skills/baozi-review/SKILL.md`. Ask it to run the `code-review` and `standards` sources of that file's step 6 on this diff, `code-review` with the argument `high` and no range so it reads the uncommitted change, to keep only findings on lines this diff changed, and to return 🔴, 🟡, and 🟢 findings as `file:line: finding`, writing no `review.md`. Without the Agent tool, say so, review the diff yourself, and record the reviewer as `self`. An open 🔴 goes back to step 2, and steps 3 to 5 run again.
6. Run `sh .claude/scripts/task-new.sh --kind quick . <slug>`, then run `sh .claude/scripts/task-doc.sh . <task-name> quick-summary`, where `<task-name>` is the last part of the path `task-new.sh` prints. Fill every section from steps 1 to 5 and the Commit section with the commit message and branch, and set the status to `> [!SUCCESS] Complete`.
7. Commit, then push.
   1. Stage the step 1 files, the step 4 test, and the task folder, each with `git add -A -- <path>`. When `git status --porcelain -- knowledge-base/tasks/README.md` prints a line, stage `knowledge-base/tasks/README.md` the same way, because the task dashboard hook regenerated it. Leave every other path unstaged and name it in the report.
   2. Commit in the convention from `CONVENTIONS.md`, or as `fix: <request>` without one.
   3. Push with `git push -u origin <branch>`, and the user answers the permission prompt. The `Bash(git push *)` ask rule raises that prompt in every permission mode, `auto` included, so ask no chat question first. A project whose `settings.local.json` lists `Bash(git push *)` under `allow` gets no prompt. Never force, and never pass `--no-verify`. When the prompt is denied, as in a session nobody can answer, or git refuses the push, show what was returned, report `Pushed: no`, tell the user the commit is local, and give them `! git push -u origin <branch>` to run. Never retry the push or change a permission rule.

## Rules

- **The yes in step 1 covers the kind and the files.** A file outside that list needs a new yes, or the task moves to `fix`.
- **A gate refusal moves the task out of the lane.** Never split or trim the change to get under the gate.
- Never edit a test's expectation to make it pass. A change that needs one is not quick.

## Output shape

    Kind: quick. Files: src/components/SaveButton.tsx
    Gate: passed (1 file)
    Test: SaveButton.test.tsx failed before, passes after; 214 passed
    Review: baozi-reviewer, 0 🔴, 1 🟢
    Committed: fix: change the Save button text (2 files)
    Pushed: main @ 4c2a9e1
    Summary: tasks/2026-10-18-save-button-text/summary.md

When the push prompt is denied:

    Committed: fix: change the Save button text (2 files)
    Pushed: no, the permission prompt was denied. The commit is local.
    Run: ! git push -u origin main

When the gate refuses:

    ✗ 52 lines changed, Quick max lines is 40

    The change stays in the working tree. This is a fix, not a quick change.

    → Next: /baozi-task "change the Save button text"
