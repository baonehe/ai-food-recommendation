---
name: b-hotfix
description: Write the requirement and the plan for an urgent bug in one sitting, then hand off to /b-implement
argument-hint: "[\"what is broken\"]"
---

# /b-hotfix ["what is broken"]

The short path for an urgent bug. It asks three questions, writes `requirement.md` and `plan.md` together, and takes one explicit yes for both. `/b-implement`, `/b-test`, `/b-review`, and `/b-ship` still run after it, with every gate they hold. When the argument names an existing task that `task-list.sh` routes to `/b-hotfix`, it finishes that task instead, and skips step 4.

## Steps

1. Run `sh .claude/scripts/kb-status.sh . --gate`. If it exits non-zero, print its output verbatim and **stop**. Do not offer to continue anyway.
2. Read `SCOPE.md`, `ARCHITECTURE.md`, `CONVENTIONS.md`, and any `domain/` file that looks related. Note each `domain/` page you read and the rule in it that applies.
3. Ask these three questions in one message, in the format of `.claude/rules/autonomy.md`, each with a one-line guess at the answer on its `➡️` line:
   - **Symptom.** What fails, for whom, since when, and the exact error.
   - **Reproduction.** The steps or the input that make it fail every time.
   - **Rollback.** How the fix is undone if it makes things worse.

   When the caller already holds an answer and names its source, such as a Plane bug report the caller read, show that answer as the question's answer with its source, and ask only the questions still open. Step 7 shows each given answer with the files, before the one yes.

   If the answers show that the fix needs a design choice, say so and point at `/b-task "…"`. Stop there. A hotfix is not a way around `/b-plan`.
4. Pick a short slug (2 to 4 words, kebab-case). It takes no stop of its own, because step 7 names it. Run `sh .claude/scripts/task-new.sh --kind hotfix . <slug>`. It writes both files, the plan with Kind `hotfix`.
5. Fill `requirement.md`:
   - **What the client asked for**. The symptom in the reporter's words, unedited.
   - **What this actually means**. The bug, restated after the questions.
   - **Acceptance criteria**. The reproduction no longer fails, and a test fails before the fix and passes after it.
   - **Out of scope**. At least one entry. A hotfix fixes the symptom and nothing near it.
   - **Questions asked**. The three questions from step 3 and the answers, one per line, a given answer with its source.
   - **Recorded rules checked**. Each `domain/` page read in step 2, the rule in it that applies, and whether the fix conflicts with it. Name every conflict to the user before step 7. If no page applies, write `None:` and the reason.
6. Fill `plan.md`:
   - **Options considered**. The fix, and the revert or workaround that would also stop the symptom. Recommend one.
   - **Breakdown**. The first item writes the test that reproduces the bug.
   - **Files to touch**. Every path the fix changes, and at least one test path, between the scope markers. `.claude/scripts/test-path.sh` defines what counts as a test path.
   - **Patterns to mirror**. The code the fix should look like, as `path:start-end` and what to copy from it, or `None:` and the reason.
   - **Blast radius**. When the scope changes something code outside it depends on, invoke the `blast-radius` skill (Skill tool) and write its result here. Otherwise write `None:` and the reason.
   - **Answered up front**. Fill all four lines as `/b-plan` step 8 specifies and show them with the files before the one yes. Keep the three hotfix questions in step 3 as one round.
   - **Test seams**. Name what the reproducing test catches and misses.
   - **Risks**. What could break that the file list does not cover.
   - **Rollback**. The answer to the rollback question.
7. Show the user both files and the slug, and get one explicit yes that covers both. "Ok," "sounds good," and silence do not count. Ask "yes, or what would you change?" and fold in corrections until the answer is unambiguous. If the user gives a different slug, rename the task before the yes takes effect: move the task folder, change the slug in the H1 of each file in it, and run `sh .claude/scripts/task-dashboard.sh .`. A rename is allowed only while the requirement is not Agreed. On the yes, in this order:
   1. In `requirement.md`, change the status callout under the H1 from `> [!NOTE] Draft` to `> [!SUCCESS] Agreed` and set `Updated` to today.
   2. In `plan.md`, replace `{{REQUIREMENT}}` with the output of `sh .claude/scripts/plan-gate.sh --requirement-sum . <task-name>`, change the status callout to `> [!SUCCESS] Approved`, and set `Updated` to today.
   3. Run `sh .claude/scripts/requirement-gate.sh . <task-name>`, then `sh .claude/scripts/plan-gate.sh . <task-name>`. Both must pass. If either refuses, set both files back to Draft, fix what it names, and ask again.
8. End with `→ Next: /b-implement`. If the user stops before the yes, both files stay Draft; end with `→ Next: /b-hotfix <task-name>`.

## Rules

- **The gate is an explicit yes, not the absence of an objection.** One yes covers both files, so show both before asking.
- Do not write any code in this step. `/b-implement` writes the reproducing test first.
- Never mark either file Agreed or Approved without that yes.
- Never write inside `.claude/`.

## Output shape

    Requirement: tasks/2026-10-06-login-500/requirement.md   Agreed
    Plan:        tasks/2026-10-06-login-500/plan.md          Approved, Kind hotfix

    Scope: 2 paths, 1 test path

    → Next: /b-implement
