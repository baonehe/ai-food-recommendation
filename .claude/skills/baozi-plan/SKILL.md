---
name: baozi-plan
description: Turn a written requirement into an approach and a committed file scope
argument-hint: "[task-name]"
---

# /baozi-plan [task-name]

Plans the named task, or the newest task that has a requirement but no plan.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-plan` prints. If it exits 1, say so and point at `/baozi-task "…"`.
2. Read the requirement and any existing plan to select the knowledge-base pages this task needs. Run `sh .claude/scripts/kb-status.sh . --gate --needs ARCHITECTURE.md --needs CONVENTIONS.md`, adding one `--needs <kb-relative-file>` for each `domain/`, `modules/`, or `decisions/` page needed by that requirement or plan. Print the warnings and progress. If it exits non-zero, print its output verbatim and **stop**. Unrelated setup, testing, and operations pages only warn.
3. Run `sh .claude/scripts/requirement-gate.sh . <task-name>`. If it fails, print its output verbatim and **stop**. A plan starts only from an Agreed requirement that records the questions asked and the recorded rules checked.
4. If `plan.md` exists, read its status with `sh .claude/scripts/task-step.sh --status . <task-name> plan`:
   - `Draft`: nobody approved it. Revise it in place, never versioned, then run step 9.
   - `Approved`: rename it to the next free `plan.vN.md` and say so, even when `plan-gate.sh` now refuses it because `requirement.md` changed. Never overwrite an approved plan silently.
5. Read `requirement.md`, `ARCHITECTURE.md`, `CONVENTIONS.md`, and the related `domain/`, `modules/`, and `decisions/` files. Before writing options, name any decision the requirement contradicts or option a decision rejected. Then write the questions the plan needs answered about today's code: where a similar feature lives, which helper, component, standard library call, or installed dependency already does part of this, the naming and error handling around the files to touch, and a test of the same kind. Dispatch one `Explore` agent with those questions and nothing else, never the requirement, so what the requirement wants does not steer the search. Ask for facts, each with its `file:line`, and no opinions. Without the Agent tool, answer the questions from the code yourself.

   Then agree the scope with the user before any plan text. Show the files to create or modify, the behavior in scope, and the behavior out of scope, in the question format of `.claude/rules/autonomy.md`, and wait for the yes. Revise and ask again until the answer is unambiguous.
   - When an earlier `plan.vN.md` or a Draft `plan.md` holds an **Agreed scope**, start from it and ask only when this plan needs a change to it.
   - Skip the question when approval at the `trusted` or `continuous` level applies, and leave **Agreed scope** empty.
6. Run `sh .claude/scripts/task-doc.sh --keep RISK . <task-name> plan`. When it refuses for KIND, ask for the Kind, then rerun with `KIND=<kind>`. Pick one of `feature`, `fix`, `refactor`, `hotfix`, `perf`, or `visual-parity`, the kinds `plan-gate.sh` accepts.
7. Follow `writing-plans.md` in `.claude/skills/baozi-plan/` with `requirement.md` and the step 5 context, and draft the breakdown from it.
8. Run `sh .claude/scripts/playbook-section.sh <kind> baozi-plan` for the plan's Kind, which prints the In `/baozi-plan` section of `.claude/playbooks/<kind>.md` or nothing, and follow it while you fill the plan:
   - **Agreed scope**. The answer from step 5, word for word.
   - **Two options.** If the second is obviously bad, you have not found the real second option yet.
   - **Breakdown**. Ordered items, each independently checkable.
   - **Files to touch**. Every file to create or modify, one `- path/from/repo/root.ext` per line, between the scope markers, at least one. `/baozi-implement` enforces the list: a missing file means an interruption later, and padding defeats it.
   - **Patterns to mirror**. The code from step 5, one `path:start-end` line each with what to copy from it. Point at the code; never paste it. With nothing comparable, write `None:` and the reason. Then read the plan as someone new to the codebase, and name anything they would still have to search for.
   - **Blast radius**. When the scope changes something code outside it depends on, such as a shared function, a type, a wire format, a lifecycle hook, or a config default, follow `blast-radius.md` in `.claude/skills/baozi-plan/` and write each dependent and how it was checked. No diff exists yet, so its step 1 reads the planned change in **Files to touch** and **Breakdown**, and its steps 2 to 4 apply as written. Its step 5 may run a throwaway probe script from a temporary directory outside the repo, which writes nothing in the repo and is not part of the change. A fact no probe reaches stays at its rung, and the plan says so. Otherwise write `None:` and the reason. `plan-gate.sh` refuses the plan while it is empty.
   - **Answered up front**. Require `Tests` with the full-suite command, or `Waived` with the user's reason. Add `Unused code`, `Base`, and `Questions the build may raise` only when the task needs them. When present, `Unused code` is `delete` or `keep`, `Base` is the ref `base-ref.sh` prints, and each build question has its answer or `None:` with a reason. If a needed base ref is unknown, ask which branch the task starts from and set it with `sh .claude/scripts/base-ref.sh --set . <branch>`.
   - **Test seams**. Each seam, what it catches, and what it misses. Prefer the highest seam the code already has.
   - **Replaced tests**. Empty unless the playbook asks for it.
   - **Features to verify**. Only when the project has a `verify-` skill and `knowledge-base/features/` holds entries. Read `knowledge-base/features/README.md` and list, one backticked file name without `.md` per bullet, each entry with a file in scope behind one of its entry points, or whose behavior the requirement changes. `/baozi-test` drives each, and `test-gate.sh` refuses a report that skips one. Empty otherwise.
   - **Risks**. What could break that the file list does not cover. Set the header's `Risk` to `low`, `medium`, or `high`. Use `high` for a risky review domain from `risky-domains.txt`, a migration, or a config default. Use `low` for docs-only or test-only work outside those domains, or an isolated change with a local revert. Use `medium` when other code depends on the change but it has a tested way back. Record the reason under **Risks**. The summary requirements follow `.claude/references/summary-sections.md`.
   - **Rollback**. How this is undone after merge.
9. Run the critique only when step 10 will ask the user to approve the plan. Skip the critique when approval at the `trusted` or `continuous` level applies, or approval by `flow` below.
   - Run it at most as many times on one plan as `sh .claude/scripts/flow-config.sh . critique-rounds` prints. After the first run, run it again only when **Options considered**, **Breakdown**, or **Files to touch** changed since the last run, never for a recorded answer alone.
   - Dispatch a fresh `baozi-reviewer` agent through the Agent tool. Follow the plan critique exception in `.claude/references/role-tab.md`.
   - Use the prompt in `.claude/skills/baozi-plan/builder-check-prompt.md`. Set `[DOMAIN]` to `software engineer`. Fill `[DOCUMENT_PATH]` with `knowledge-base/tasks/<task-name>/requirement.md` and `knowledge-base/tasks/<task-name>/plan.md`.
   - The reviewer returns ranked questions only and writes no file. If it returns "nothing important left", show that result.
   - Keep for step 10 only the questions about data that is deleted or published, security, or an API contract. Answer every other question yourself with the answer the code and the requirement support best, write it under **Answered up front** with `(decided without asking)`, and revise the plan to match.
   - Without the Agent tool, keep the self-review in `writing-plans.md` and continue to step 10.
10. Before you show the plan, name every file in **Files to touch** that is not in **Agreed scope**, and every file in it that the plan no longer touches. When there is one, ask for a new yes on the scope first and write it into **Agreed scope**. A plan approved by `flow` below that needs such a file asks the user too.

    Show the plan with the reviewer's questions kept in step 9, its Answered up front answers, including each one decided without asking, and who builds it, and ask the user to approve or change it. The builder is the `baozi-coder` tab when Find the tab in `.claude/references/role-tab.md` finds one, and this session otherwise. Ask for a missing `Tests` or `Waived` answer and any unfinished optional field in the same message. On a change, revise, run step 9 again when its rules allow, and ask again. On an explicit yes, run `sh .claude/scripts/task-approve.sh plan . <task-name>`, which must pass. A `baozi-conductor` that runs as a subagent hands this approval back, as What stops the flow in `.claude/skills/baozi-help/conduct.md` says. On exit 1, the plan stays Draft. If the gate reports that `requirement.md` changed, re-read the requirement, revise the plan, write the new checksum, and repeat from step 9 under its rules.

   When `sh .claude/scripts/autonomy-level.sh .` prints `continuous`, `sh .claude/scripts/continuous-approval.sh . <task-name>` exits 0, and `Tests` or `Waived` and every optional field present are filled, ask nothing: run `sh .claude/scripts/task-approve.sh --by continuous plan . <task-name>` and handle exit 1 as above. Ask for any unfinished field. An omitted optional field needs no answer.

   When `baozi-conductor` sent a review repair, `sh .claude/scripts/flow-config.sh . planner-decides` prints `yes`, and `plan.v1.md` exists, ask nothing. Answer each open finding in `review.md` in the plan, write each answer under **Answered up front** with `(decided without asking)`, then run `sh .claude/scripts/task-approve.sh --by flow plan . <task-name>` and handle exit 1 as above. `plan-gate.sh` accepts `flow` only while `plan.v1.md` holds the user's own approval and `plan.md` adds no path to the scope of the newest `plan.vN.md` the user approved, other than one `scope-extend.sh` recorded under **Scope changes** in `progress.md`. A plan that needs a new path asks the user, as step 10 says.
11. Once Approved, run `sh .claude/scripts/task-size.sh . <task-name>` and print its tier and reason on one line, such as `Size: small (2 paths in scope)`. A trivial or small task ships without a lesson unless the developer asks for one. End with `→ Next: /baozi-implement`. If the user stops before approving, the plan stays Draft; end with `→ Next: /baozi-plan`.

## Rules

- Do not write any code in the repo in this step.
- Never mark a plan Approved without the user's explicit yes to it, except a trivial or small plan `/baozi-task` approves at the trusted level (`Approved by` `trusted`) a plan of a task an approved map links at the continuous level (`Approved by` `continuous`), and a repair plan after the user approved `plan.v1.md` when `.claude/flow.yml` sets `planner-decides: yes` (`Approved by` `flow`). `plan-gate.sh` checks that field.
- Never put a file in the scope list "just in case". The list is a promise.
- When the requirement's open questions change the approach, ask them before proposing options.

## Related

- [The builder check prompt](builder-check-prompt.md)
- [The role tab rule](../../references/role-tab.md)
