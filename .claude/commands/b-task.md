---
name: b-task
description: Capture a client request as a written requirement, or list existing tasks
argument-hint: "[\"what the client asked for\"]"
---

# /b-task ["what the client asked for"]

With no argument: lists every task and where it stands. With an argument: turns a raw request into a written requirement. When the argument names an existing task whose `requirement-gate.sh` fails, it finishes that requirement instead, with its Draft plan when the Kind is `fix`, `feature`, or `refactor`, and skips steps 3, 5, and 6.

## Steps without an argument

1. Run `sh .claude/scripts/task-list.sh .`.
2. Print it as a readable table with a Kind column, which is the fourth field of each row and `-` when the task has no Kind yet. For an `on-hold` task, show the reason from the `On hold:` line in its `requirement.md`. If there are none, say so.
3. End with `New task: /b-task "description"`.

## Steps with an argument

1. Run `sh .claude/scripts/kb-status.sh . --gate`. If it exits non-zero, print its output verbatim and **stop**. Do not offer to continue anyway.
2. Read `SCOPE.md`, `GLOSSARY.md`, optional `DECLINED.md`, and any `domain/` or `decisions/` entry that relates to the request. Search the code for the requested behavior and note where you looked. Name any word the user uses differently from `GLOSSARY.md`, any decision the request contradicts or option a decision already rejected, and any similar request recorded in `DECLINED.md`, before proposing options. When `GLOSSARY.md` or `decisions/` holds no entry, skip that check without comment. Note each `domain/` page you read and the rule in it that applies. When an existing task holds `questionnaire.md`, read it as a given source. Before the question rounds, show each filled `Answer:` with source `questionnaire.md` and do not ask it again. Keep every empty `Answer:` in the interview frontier.
3. Pick the kind. Read the Use when section of every file in `.claude/playbooks/`, and pick the playbook the request fits. A request no playbook fits is `feature`, `fix`, or `refactor`, as the plan template defines them. Name the kind and the reason for it before the first question, in one line. The pick takes no yes of its own: the next approval covers it, and a user who names another kind switches the task to it. A request to find what to refactor is the `architecture-scan` playbook.
   - Once the playbook is picked, run `sh .claude/scripts/playbook-section.sh <playbook> b-task`, and follow what it prints before any question. It says whether to go on with step 4 or stop. When it prints nothing, go on with step 4. Reading the Use when lines is not enough, because the rules of the kind are in what the script prints.
4. Invoke the `brainstorming` skill (Skill tool), then read and follow `.claude/references/task-interview.md` for every question before step 5. Do not ask ad hoc.
5. Pick a short slug (2 to 4 words, kebab-case). It takes no stop of its own, because step 8 names it.
6. Run `sh .claude/scripts/task-new.sh . <slug>`.
7. Fill `requirement.md`:
   - **Kind**. The kind from step 3, in the header field.
   - **What the client asked for**. Their words, unedited.
   - **What this actually means**. Your restatement after the questions.
   - **Acceptance criteria**. Each one checkable by someone who did not write the code. Reject your own vague ones.
   - **Out of scope**. At least one entry. There is always something.
   - **Open questions**. Anything still unresolved, including each questionnaire question whose `Answer:` is empty.
   - **Questions asked**. Each question considered in step 4 and its answer, one per line. Include an answer shown before the rounds with its source. A filled questionnaire answer names `questionnaire.md` as its source.
   - **Recorded rules checked**. Each `domain/` page read in step 2, the rule in it that applies, and whether the request conflicts with it. Name every conflict to the user before step 8. If no page applies, write `None:` and the reason.
8. Show the user the finished requirement and the slug, and get an explicit yes on it. "Ok," "sounds good," and silence do not count. Ask "yes, or what would you change?" and fold in corrections until the answer is unambiguous. If the user gives a different slug, rename the task before the status change: move the task folder, change the slug in the H1 of each file in it, and run `sh .claude/scripts/task-dashboard.sh .`. A rename is allowed only while the requirement is not Agreed. On the yes, change the status callout under the H1 from `> [!NOTE] Draft` to `> [!SUCCESS] Agreed`, set `Updated` to today, and run `sh .claude/scripts/requirement-gate.sh . <task-name>`. It must pass. Only then end with `→ Next: /b-plan`.

   A `feature` or `refactor` has the plan from step 3. First run `sh .claude/scripts/autonomy-level.sh .`. When it prints `continuous`, run `sh .claude/scripts/continuous-approval.sh . <task-name>`. When that exits 0, a map the user approved for a continuous run links this task, so take no yes: show the requirement and the slug, change the status to Agreed, run `requirement-gate.sh`, and apply the order `/b-hotfix` step 7 lists to the plan with the field `Approved by` set to `continuous` in the header callout of `plan.md`, after `Requirement`. This holds for every size tier. An answer that changes the spec is still asked, in this sitting. End with `→ Next: /b-implement`. When it exits 1, print its output and go on below as at any other level. Otherwise its size tier decides what the yes covers:
   - Tier `trivial` or `small`: run `sh .claude/scripts/autonomy-level.sh .`.
     - It prints `trusted`: show the requirement and the slug, name the plan's path, and say that the plan is approved without asking. The yes covers the requirement. On the yes, apply the order `/b-hotfix` step 7 lists, and in its second item add the field `Approved by` with the value `trusted` to the header callout of `plan.md`, after `Requirement`, written like the fields already there. Then end with `→ Next: /b-implement`.
     - It prints `guided`: show both files and the slug, and take one yes for both, as `/b-hotfix` step 7 does. On the yes, apply it in the order `/b-hotfix` step 7 lists, then end with `→ Next: /b-implement`.
   - Any other tier, or a non-zero exit from `task-size.sh`: show the requirement alone, and leave the plan Draft. After the requirement gate passes, replace `{{REQUIREMENT}}` in `plan.md` with the output of `sh .claude/scripts/plan-gate.sh --requirement-sum . <task-name>`, so `/b-plan` can approve the Draft without a checksum loop. End with `→ Next: /b-plan`.

## Rules

- **The gate is an explicit yes, not the absence of an objection.** A vague acknowledgment means the user isn't confident either. Ask what's still unclear rather than treat it as confirmation.
- Never write acceptance criteria the user did not agree to.
- Never mark a plan Approved without the user's explicit yes. The two exceptions are a trivial or small plan at the trusted level, where the yes to the requirement covers the plan and the field `Approved by` is `trusted`, and a plan of a task that an approved map links at the continuous level, where the field is `continuous`. `plan-gate.sh` checks that field.
- "Works correctly", "is fast", "looks good" are not acceptance criteria. Convert each into something measurable or ask what would count.
- Do not start designing a solution here. That is `/b-plan`, except on the one-sitting paths of `fix`, `feature`, and `refactor`, which draft the plan in step 3.
- Never write inside `.claude/`.

## Output shape for the listing

    Tasks in this project:

      2026-07-31-export-excel     ⏸ implementing   → /b-implement
      2026-07-28-sso-login        ⏸ on-hold        waiting for the client certificate
      2026-07-24-fix-login        ✅ shipped
      2026-07-20-refactor-auth    ⏸ specified      → /b-plan

    New task: /b-task "description"
    Pause a task: add an "On hold: <reason>" line to its requirement.md
