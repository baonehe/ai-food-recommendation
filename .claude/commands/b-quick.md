---
name: b-quick
description: Make a small text, style, or position change, test it, review the diff, then commit and push
argument-hint: "\"what to change\""
disable-model-invocation: true
---

# /b-quick "what to change"

The quick lane from `.claude/playbooks/quick.md`, for a change too small for the full chain. It writes no requirement and no plan. It ends in one commit, pushed after the user's yes, and one `summary.md`. `quick-gate.sh` moves a change that grows past the lane to the `fix` chain.

## Steps

1. Read the request (`$ARGUMENTS`) and the Use when section of `.claude/playbooks/quick.md`. If the request touches logic, an API, data, or a test's expectation, say which kind it is, `fix` or `feature`, and why, end with `→ Next: /b-task "<request>"`, and **stop**. Otherwise name the files to change and a short slug (2 to 4 words, kebab-case), and take one explicit yes for the kind `quick`, the files, and the slug. "Ok" and silence do not count.
2. Make the change, in the named files only.
3. Run `sh .claude/scripts/quick-gate.sh .`. If it exits 1, print its output verbatim and **stop**. Leave the change in the working tree. Say the task moves to `hotfix` when it is urgent, otherwise to `fix`, and end with `→ Next: /b-hotfix "<request>"` or `→ Next: /b-task "<request>"`. If it exits 2, print its output and stop. The gate leaves out a test file the change adds, so it answers the same before and after step 4. A test file that already existed and was edited counts like any other path.
4. Test that one bug. Write a test that checks the change. Run it with the change set aside by `git stash push -- <files from step 1>`, record that it fails, run `git stash pop`, and record that it passes. Then run the test command from `knowledge-base/TESTING.md`. A visual change that no test can see gets a screenshot before and after instead, taken the same way. A failed run goes back to step 2.
5. Review the diff. Dispatch the `bao-reviewer` agent (Agent tool), so the review runs in a context that did not write the change. Give it `git diff HEAD`, every untracked file the change added, the request, and the review skills `sh .claude/scripts/skill-select.sh .` prints. Ask it to review only this diff and return its findings as 🔴, 🟡, and 🟢, each as `file:line: finding`. It writes no `review.md`. If the Agent tool is unavailable, say so, review the diff yourself, and record the reviewer as `self`. An open 🔴 finding goes back to step 2, and steps 3 to 5 run again.
6. Run `sh .claude/scripts/task-new.sh --kind quick . <slug>`, then write `summary.md` in `knowledge-base/<the path it prints>` from `.claude/templates/task-lifecycle/quick-summary.md`, substituting `{{SLUG}}` and `{{DATE}}`. Fill every section from steps 1 to 5, and the Commit section with the commit message and the branch. Change the status to `> [!SUCCESS] Complete`.
7. Commit, then push.
   1. Stage the files from step 1, the test from step 4, and the task folder, each with `git add -A -- <path>`. When `git status --porcelain -- knowledge-base/tasks/README.md` prints a line, stage `knowledge-base/tasks/README.md` the same way, because the task dashboard hook regenerated it. Leave every other path unstaged and name it in the report.
   2. Commit in the project's commit convention from `CONVENTIONS.md`. Without one, write `fix: <request>`.
   3. Run `git push -u origin <branch>`. The permission prompt is the user's yes. Never force, and never pass `--no-verify`. If the push is refused, show git's message and stop.

## Rules

- **The yes in step 1 covers the kind and the files.** A file outside that list needs a new yes, or the task moves to `fix`.
- **A gate refusal moves the task out of the lane.** Never split the change or trim it to get under the gate.
- Never edit a test's expectation to make it pass. A change that needs one is not quick.
- Never write inside `.claude/`.

## Output shape

    Kind: quick. Files: src/components/SaveButton.tsx
    Gate: passed (1 file)
    Test: SaveButton.test.tsx failed before, passes after; 214 passed
    Review: bao-reviewer, 0 🔴, 1 🟢
    Committed: fix: change the Save button text (2 files)
    Pushed: main @ 4c2a9e1
    Summary: tasks/2026-10-18-save-button-text/summary.md

When the gate refuses:

    ✗ 52 lines changed, Quick max lines is 40

    The change stays in the working tree. This is a fix, not a quick change.

    → Next: /b-task "change the Save button text"
