---
name: baozi-task
description: Capture a client request as a written requirement, or list existing tasks
argument-hint: "[\"what the client asked for\"]"
---

# /baozi-task ["what the client asked for"]

With no argument, lists every task and where it stands. With an argument, turns a raw request into a written requirement. When the argument names an existing task whose `requirement-gate.sh` fails, it finishes that requirement instead, with its Draft plan for Kind `fix`, `feature`, or `refactor`, and skips steps 3, 5, and 6.

## Steps without an argument

1. Run `sh .claude/scripts/task-list.sh .`.
2. Print it as a readable table with a Kind column, the fourth field of each row, or `-` when the task has no Kind yet. For an `on-hold` task, show the reason from the `On hold:` line in its `requirement.md`. If there are no tasks, say so.
3. End with `New task: /baozi-task "description"`.

## Steps with an argument

1. Run `sh .claude/scripts/kb-status.sh . --gate` and print its output. No task exists yet, so unfilled pages only warn. On an error, print its output verbatim and **stop**.
2. Select the knowledge-base pages the request needs. Run `sh .claude/scripts/kb-status.sh . --gate --needs SCOPE.md`, adding one `--needs <kb-relative-file>` for each related `domain/` or `decisions/` page needed for this request. Include an existing `GLOSSARY.md` only when the request needs its terms. Print the warnings and progress. On a non-zero exit, print its output verbatim and **stop**. Then read those pages and optional `DECLINED.md`. Search the code for the requested behavior and note where you looked. Before proposing options, name any word the user uses differently from `GLOSSARY.md`, any decision the request contradicts or option a decision rejected, and any similar request in `DECLINED.md`. Skip a check silently when its file holds no entry. Note each `domain/` page read and the rule in it that applies.

   When an existing task holds `questionnaire.md`, read it as a given source. Before the question rounds, show each filled `Answer:` with source `questionnaire.md` and do not ask it again. Keep every empty `Answer:` in the interview frontier.
3. Pick the kind. Read the Use when section of every file in `.claude/playbooks/` and pick the playbook the request fits. A request to find what to refactor is the `architecture-scan` playbook. A request no playbook fits is `feature`, `fix`, or `refactor`, as the plan template defines them. Name the kind and the reason in one line before the first question. The pick takes no yes of its own: the next approval covers it, and a user who names another kind switches to it.
   - Then run `sh .claude/scripts/playbook-section.sh <playbook> baozi-task` and follow what it prints before any question, since the kind's rules are there and not in the Use when lines. It says whether to go on with step 4 or stop. When it prints nothing, go on.
4. Follow `.claude/references/task-interview.md` for every question before step 5. Do not ask ad hoc.
   - Before you show the last round, the one that holds the drafted requirement, get a fresh reader's paraphrase of the draft, so a misreading shows before the yes. Start one `general-purpose` subagent with the Agent tool, in the foreground with a fresh context, never a fork, because a fork inherits this conversation. Pass `run_in_background: false` on that Agent call, because a call that leaves it out can start as a background task. Give it the drafted requirement in the fields step 7 lists and nothing else from this session. Ask it to read the code it needs, change no file, and return three parts: **What this asks for**, in its own words; **What exists today, per this requirement**, checked against the code; and **What I could not tell**, each part it could not paraphrase or that reads two ways.
   - Where the paraphrase misreads an acceptance criterion or lists an item under **What I could not tell**, rewrite that part of the draft once, without a second subagent. A gap only the user can close becomes one more question in that round, with its ➡️ line. Show the paraphrase below the drafted requirement, so the user compares the two before answering. Without the Agent tool, skip the paraphrase and say so in that round.
5. Pick a short slug, 2 to 4 words in kebab-case. It takes no stop of its own, because step 8 names it.
6. Run `sh .claude/scripts/task-new.sh . <slug>`.
7. Fill `requirement.md`:
   - **Kind**. The kind from step 3, in the header field.
   - **What the client asked for**. Their words, unedited.
   - **What this actually means**. Your restatement after the questions.
   - **Acceptance criteria**. Each checkable by someone who did not write the code. Reject your own vague ones.
   - **Out of scope**. At least one entry. There is always something.
   - **Open questions**. Anything unresolved, including each questionnaire question whose `Answer:` is empty.
   - **Questions asked**. Each question from step 4 and its answer, one per line, including answers shown before the rounds with their source. A filled questionnaire answer names `questionnaire.md`.
   - **Recorded rules checked**. Each `domain/` page from step 2, the rule that applies, and whether the request conflicts with it. Name every conflict to the user before step 8. If no page applies, write `None:` and the reason.
8. Show the finished requirement and the slug, and get an explicit yes. Ask "yes, or what would you change?" and fold in corrections until the answer is unambiguous.
   - A bare `yes` to the last interview round, which shows the drafted requirement and the slug, is the yes of this step. Write `requirement.md` from that draft in step 7, with the slug the round showed, and do not ask again.
   - This yes covers the requirement alone. Where a tier below takes one yes for the requirement and the plan, show both files and take that yes.
   - Any other reply keeps this step as written: fold in the corrections, show the requirement, and ask.
   - A different slug renames the task, only while the requirement is not Agreed. Run `sh .claude/scripts/task-rename.sh . <task-name> <new-slug>`. The script refuses unless the requirement is Draft.
   - On the yes, run `sh .claude/scripts/task-approve.sh requirement . <task-name>`, which must pass. A `baozi-conductor` that runs as a subagent hands this approval back, as What stops the flow in `.claude/skills/baozi-help/conduct.md` says. Then end with `→ Next: /baozi-plan`.

   A `feature` or `refactor` already has its plan from step 3, and the autonomy level and size tier decide what the yes covers. Run `sh .claude/scripts/autonomy-level.sh .` and `sh .claude/scripts/task-size.sh . <task-name>`.
   - **`continuous`.** Run `sh .claude/scripts/continuous-approval.sh . <task-name>`. When it exits 0, a map the user approved for a continuous run links this task, so take no yes, at any size tier: show the requirement and the slug and apply the approval order in `.claude/references/one-sitting-plan.md` with `--by continuous`. An answer that changes the spec is still asked, in this sitting. End with `→ Next: /baozi-implement`. When it exits 1, print its output and go on as below.
   - **Tier `trivial` or `small`, level `trusted`.** Show the requirement and the slug, name the plan's path, and say the plan is approved without asking. The yes covers the requirement. On the yes, apply the approval order in `.claude/references/one-sitting-plan.md` with `--by trusted`. End with `→ Next: /baozi-implement`.
   - **Tier `trivial` or `small`, level `guided`.** Show both files and the slug and take one yes for both. On the yes, apply the approval order in `.claude/references/one-sitting-plan.md` without `--by` and end with `→ Next: /baozi-implement`.
   - **Any other tier, or a non-zero exit from `task-size.sh`.** Show the requirement alone and leave the plan Draft. After the requirement gate passes, replace `{{REQUIREMENT}}` in `plan.md` with the output of `sh .claude/scripts/plan-gate.sh --requirement-sum . <task-name>`, so `/baozi-plan` can approve the Draft without a checksum loop. End with `→ Next: /baozi-plan`.

## Rules

- **The gate is an explicit yes, never the absence of an objection.** "Ok", "sounds good", and silence do not count. A vague acknowledgment means the user is not confident either, so ask what is still unclear.
- Never write acceptance criteria the user did not agree to. "Works correctly", "is fast", and "looks good" are not criteria: make each measurable, or ask what would count.
- Never mark a plan Approved without the user's explicit yes, except a trivial or small plan at the trusted level (`Approved by` `trusted`) and a plan of a task an approved map links at the continuous level (`Approved by` `continuous`). A repair plan `/baozi-plan` approves by `flow` is the third exception. `plan-gate.sh` checks that field.
- Do not design a solution here. That is `/baozi-plan`, except on the one-sitting paths of `fix`, `feature`, and `refactor`, which draft the plan in step 3.

## Output shape for the listing

    Tasks in this project:

      2026-07-31-export-excel     ⏸ implementing   → /baozi-implement
      2026-07-28-sso-login        ⏸ on-hold        waiting for the client certificate
      2026-07-24-fix-login        ✅ shipped
      2026-07-20-refactor-auth    ⏸ specified      → /baozi-plan

    New task: /baozi-task "description"
    Pause a task: add an "On hold: <reason>" line to its requirement.md
    Skip a step: set "<step>.skipped: yes" and "<step>.reason: <why>" in its steps.yml
