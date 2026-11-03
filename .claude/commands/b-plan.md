---
name: b-plan
description: Turn a written requirement into an approach and a committed file scope
argument-hint: "[task-name]"
---

# /b-plan [task-name]

Plans the named task, or the newest task that has a requirement but no plan.

## Steps

1. Run `sh .claude/scripts/kb-status.sh . --gate`. If it fails, print and stop.
2. Resolve the task: use the argument (`$ARGUMENTS`) if given, otherwise the newest `specified` or `drafted` task from `sh .claude/scripts/task-list.sh .`. If there is none, say so and point at `/b-task "…"`.
3. Run `sh .claude/scripts/requirement-gate.sh . <task-name>`. If it fails, print its output verbatim and **stop**. A plan starts only from an Agreed requirement that records the questions asked and the recorded rules checked.
4. If `plan.md` already exists, read its status callout under the H1:
   - `> [!NOTE] Draft`: nobody approved it. Skip to step 9 with it. A Draft is revised in place, never versioned.
   - `> [!SUCCESS] Approved`: rename it to the next free `plan.vN.md` and say so, even when `plan-gate.sh` now refuses it because `requirement.md` changed. Never overwrite an approved plan silently.
5. Read `requirement.md`, `ARCHITECTURE.md`, `CONVENTIONS.md`, and the `domain/`, `modules/`, and `decisions/` files that relate to it. Name any decision the requirement contradicts or option a decision already rejected before writing options. Then search the code for what this change should look like: a similar feature, the naming and error handling around the files to touch, and a test of the same kind.
6. Copy `.claude/templates/task-lifecycle/plan.md` into the task folder, substituting `{{SLUG}}`, `{{DATE}}`, `{{KIND}}` with the Kind recorded in `requirement.md`. Ask the user only when that field is empty, and pick one of `feature`, `fix`, `refactor`, or `hotfix`. Substitute `{{REQUIREMENT}}` with the output of `sh .claude/scripts/plan-gate.sh --requirement-sum . <task-name>`.
7. Invoke the `writing-plans` skill (Skill tool), passing it `requirement.md` and the context read in step 5. Use its output to draft the breakdown below.
8. Run `sh .claude/scripts/playbook-section.sh <kind> b-plan` for the Kind in the header of `plan.md`. It prints the In `/b-plan` section of `.claude/playbooks/<kind>.md`, or nothing when there is none. Fill the plan in, following what it prints too:
   - **Two options.** If the second one is obviously bad, you have not found the real second option yet. Keep looking.
   - **Breakdown**. Ordered items, each independently checkable.
   - **Files to touch**. Every file you expect to create or modify, one per line, `- path/from/repo/root.ext`, between the scope markers. This list is enforced during `/b-implement`; leaving something out means an interruption later, and padding it defeats the point. The list must have at least one entry. A plan with nothing between the scope markers is not finished.
   - **Patterns to mirror**. The code found in step 5, one line each as `path:start-end` and what to copy from it. Point at the code; never paste it. With nothing comparable in the codebase, write `None:` and the reason. Then read the plan as someone new to the codebase would: if they would have to search for anything to build it, name that here too.
   - **Blast radius**. When the scope changes something code outside it depends on, such as a shared function, a type, a wire format, a lifecycle hook, or a config default, invoke the `blast-radius` skill (Skill tool) and write its result here: each dependent and how it was checked. Otherwise write `None:` and the reason. `plan-gate.sh` refuses the plan while this section is empty.
   - **Answered up front**. Fill `Unused code` with `delete` or `keep`; `Tests` with the full-suite command or `Waived` with the user's reason; `Base` with the ref `base-ref.sh` prints; and `Questions the build may raise` with each anticipated question and its answer, or `None:` and the reason. When `base-ref.sh` exits 3, ask which branch the task starts from and set it with `sh .claude/scripts/base-ref.sh --set . <branch>` before approval. The approval message shows all four answers.
   - **Test seams**. Name each seam, what it catches, and what it misses. Prefer the highest seam the code already has.
   - **Replaced tests**. For a refactor expected to run fewer tests than its Baseline, name every deleted test and the existing interface test that replaces it as `- Waived: old -> replacement`. Leave it empty otherwise. The user approves these deletions with the plan.
   - **Features to verify**. Only when the project has a verification skill, a skill whose name starts with `verify-` in its skills folder, and `knowledge-base/features/` holds entries. Read `knowledge-base/features/README.md`, then list each entry the change touches as one bullet, the entry's file name without `.md`, written in backticks. An entry counts when a file in scope sits behind one of its entry points, or the requirement changes what it does. `/b-test` drives each one, and `test-gate.sh` refuses a report that skips one. With no skill, no entry, or no feature touched, leave it empty.
   - **Agents**. Leave it empty unless the user asks for more than one agent on this task. An empty section means one session in one tab. Otherwise write one `- <role> <mode>` line per agent, each role once, from the roles and modes the template's comment lists. `sh .claude/scripts/plan-agents.sh . <task-name>` prints the rows, and `plan-gate.sh` refuses the plan while it exits 1. `/b-batch` does not read the rows yet and runs one session per task. The approval message names the agents, or one session.
   - **Why one task**. Count the file list against `Max files per task` in `CONVENTIONS.md`, using 15 when it is blank. When the list is longer, leave this section empty, show the count and limit, end with `→ Next: /b-tickets <task-name>`, and stop before step 9. `/b-tickets` owns the split and its approval. Otherwise write `Within limit:` and the count.
   - **Risks**. What could break that the file list does not cover.
   - **Rollback**. How this is undone after merge.
9. Show the plan, including the four Answered up front lines, and ask the user to approve or change it. Ask for any missing answer in this same message. On a change, revise `plan.md` and ask again. On an explicit yes, change the status callout under the H1 from `> [!NOTE] Draft` to `> [!SUCCESS] Approved`, set `Updated` to today, and run `sh .claude/scripts/plan-gate.sh . <task-name>`. It must pass. If it reports that `requirement.md` changed, set the plan back to Draft, re-read the requirement, revise the plan, write the new checksum, and ask again. When `sh .claude/scripts/autonomy-level.sh .` prints `continuous`, `sh .claude/scripts/continuous-approval.sh . <task-name>` exits 0, and the four Answered up front lines are filled, ask nothing: add the field `Approved by` set to `continuous` to the header callout after `Requirement`, then approve the plan as above. A missing answer is asked as at any other level.
10. Once the plan is Approved, run `sh .claude/scripts/task-size.sh . <task-name>` and print its tier and reason on one line, such as `Size: small (2 paths in scope, limit 15)`. A trivial or small task ships without a lesson unless the developer asks for one. End with `→ Next: /b-implement`. If the user stops before approving, the plan stays Draft; end with `→ Next: /b-plan`.

## Rules

- Do not write any code in this step.
- Never mark a plan Approved without the user's explicit yes to that plan. The two exceptions are a trivial or small plan at the trusted level, which `/b-task` approves with the requirement and marks with the field `Approved by` set to `trusted`, and a plan of a task that an approved map links at the continuous level, marked with `Approved by` set to `continuous`. `plan-gate.sh` checks that field.
- Do not put a file in the scope list "just in case". The list is a promise.
- If the requirement has open questions that change the approach, stop and ask them before proposing options.
- Never write inside `.claude/`.
