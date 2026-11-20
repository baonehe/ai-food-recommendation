---
name: baozi-hotfix
description: Write the requirement and the plan for an urgent bug in one sitting, then hand off to /baozi-implement
argument-hint: "[\"what is broken\"]"
---

# /baozi-hotfix ["what is broken"]

The short path for an urgent bug. It asks three questions, writes `requirement.md` and `plan.md` together, and takes one explicit yes for both. `/baozi-implement`, `/baozi-test`, `/baozi-review`, and `/baozi-handover` still run after it, with every gate. When the argument names an existing task that `task-list.sh` routes to `/baozi-hotfix`, it finishes that task and skips step 4.

## Steps

1. Run `sh .claude/scripts/kb-status.sh . --gate --needs SCOPE.md --needs ARCHITECTURE.md --needs CONVENTIONS.md`. Print the warnings and progress. If it exits non-zero, print its output verbatim and **stop**. Other unfilled required pages only warn.
2. Select the `domain/` pages the symptom needs and rerun the same gate with one `--needs <kb-relative-file>` for each. When the symptom is not yet known, check those pages after step 3 answers it. Print the output and stop on a non-zero exit. Read `SCOPE.md`, `ARCHITECTURE.md`, `CONVENTIONS.md`, and each selected `domain/` file, noting each page read and the rule in it that applies.
3. Ask three questions in one message, in the format of `.claude/rules/autonomy.md`, each with a one-line guess on its `➡️` line:
   - **Symptom.** What fails, for whom, since when, and the exact error.
   - **Reproduction.** The steps or the input that make it fail every time.
   - **Rollback.** How the fix is undone if it makes things worse.

   When the caller already holds an answer and names its source, such as a Plane bug report, show it as the answer with its source and ask only the questions still open. Step 7 shows each given answer with the files.

   When the answers show the fix needs a design choice, say so, point at `/baozi-task "…"`, and stop. A hotfix is not a way around `/baozi-plan`.
4. Pick a short slug, 2 to 4 words in kebab-case. It takes no stop of its own, because step 7 names it. Run `sh .claude/scripts/task-new.sh --kind hotfix . <slug>`, which writes both files, the plan with Kind `hotfix`.
5. Fill `requirement.md` with the fields `/baozi-task` step 7 lists. `task-new.sh` already set Kind `hotfix`. Where a field names a `/baozi-task` step, read its step 4 as step 3 here and its step 8 as step 7 here. Three fields differ for a hotfix:
   - **What the client asked for**. The symptom in the reporter's words, unedited.
   - **Acceptance criteria**. The reproduction no longer fails, and a test fails before the fix and passes after it.
   - **Out of scope**. At least one entry. A hotfix fixes the symptom and nothing near it.
6. Fill `plan.md` with the fields `/baozi-plan` step 8 lists. Where a field names `/baozi-plan` step 5, use step 2 here and the code around the bug. These fields differ for a hotfix:
   - **Options considered**. The fix, and a revert or workaround that would also stop the symptom. Recommend one.
   - **Breakdown**. The first item writes the test that reproduces the bug.
   - **Files to touch**. At least one of the paths is a test path, as `.claude/scripts/test-path.sh` defines one.
   - **Answered up front**. The three hotfix questions stay one round.
   - **Test seams**. What the reproducing test catches and misses.
   - **Rollback**. The answer to the rollback question.
7. Show both files and the slug, and get one explicit yes for both. Ask "yes, or what would you change?" and fold in corrections until the answer is unambiguous. A different slug renames the task, only while the requirement is not Agreed. Run `sh .claude/scripts/task-rename.sh . <task-name> <new-slug>`. The script refuses unless the requirement is Draft. On the yes, apply the approval order in `.claude/references/one-sitting-plan.md`.
8. End with `→ Next: /baozi-implement`. If the user stops before the yes, both files stay Draft; end with `→ Next: /baozi-hotfix <task-name>`.

## Rules

- **The gate is an explicit yes, never the absence of an objection.** "Ok", "sounds good", and silence do not count. Never mark either file Agreed or Approved without it.
- Write no code here. `/baozi-implement` writes the reproducing test first.

## Output shape

    Requirement: tasks/2026-10-06-login-500/requirement.md   Agreed
    Plan:        tasks/2026-10-06-login-500/plan.md          Approved, Kind hotfix

    Scope: 2 paths, 1 test path

    → Next: /baozi-implement
