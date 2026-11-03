---
name: b-implement
description: Build a planned task, staying inside the plan's declared file scope
argument-hint: "[task-name]"
---

# /b-implement [task-name]

Builds the named task, or the newest task that has a plan.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest `planned` or `implementing` entry from `sh .claude/scripts/task-list.sh .`. If there is none, say so and point at `/b-plan`.
2. Run `sh .claude/scripts/plan-gate.sh . <task-name>`, even when `progress.md` exists. A re-planned task or a changed requirement needs the user's yes again. On exit 4 the plan is 2 or more days old, or has no readable date, so run the staleness check below, then run the gate again, which must exit 0. On any other failure, print its output verbatim and **stop**.
   - The staleness check reads every path `sh .claude/scripts/plan-files.sh . <task-name>` prints and every line under **Patterns to mirror**, and confirms the plan's claim about each still holds in the code. Then it acts on the result.
   - No drift: add ``Checked against code `<today>` `` to the header line of `plan.md`, or replace the date already there.
   - A fact drifted, such as a moved path or shifted lines: fix the plan text, set `Updated` to today, then add the field.
   - The drift changes the approach: set the plan back to Draft, say what changed, and end with `→ Next: /b-plan`. In a batch worktree, send it to `batch-store.sh ask` instead, as the batch rule below says.
   - Keep the result, and write it under **Decisions made without asking** in `progress.md` once step 3 has created it.
3. If `progress.md` does not exist, copy `.claude/templates/task-lifecycle/progress.md` into the task folder, substituting `{{SLUG}}`, `{{DATE}}`, and `{{START}}` (the output of `git rev-parse HEAD`, the commit the work starts from), and copy the breakdown from `plan.md` into it as unchecked items. If it exists and its **Breakdown** does not list the items of `plan.md`, the task was re-planned. Replace the breakdown with the new plan's items, keep the tick on an item whose text is unchanged, and tell the user which ticked items the new plan no longer has. When the header of `plan.md` has `Approved by` set to `trusted` or `continuous`, write a line under **Decisions made without asking** in `progress.md`: that level approved this plan without asking, and setting the plan back to Draft and running `/b-plan` undoes it.
4. First run `sh .claude/scripts/playbook-section.sh <kind> b-implement` for the Kind in the header of `plan.md`. It prints the In `/b-implement` section of `.claude/playbooks/<kind>.md`, or nothing when there is none. Follow what it prints for every item. Then read `CONVENTIONS.md` in full, `GLOSSARY.md` when it exists, and every location under **Patterns to mirror** in `plan.md`.
5. For each unchecked breakdown item, in order: a. Invoke the `test-driven-development` skill (Skill tool). Write the failing test before the code. Name the test with the project terms in `GLOSSARY.md`; skip this naming rule when the glossary holds no term entry. Mock only at a system boundary, behind one client per operation. b. Write the code for that item and nothing else. c. If the item is non-trivial per the `doubt-driven-development` skill's criteria (new branching logic, a crossed boundary, a claim tests can't check, an irreversible action), invoke it (Skill tool) before moving on. d. Run `sh .claude/scripts/scope-check.sh . <task-name>`. When this is the only task being built, a test path outside the scope passes: record its path and reason under **Scope changes** in `progress.md`. For any other path outside the scope, revert that path, record it under **Scope changes**, and leave the item unticked with its need under **Blocked on**. End with `→ Next: /b-plan` so the scope can be approved before work resumes. With two tasks building, keep the existing scope prompt. e. Tick the item in `progress.md` only when its work is in scope and complete.
6. Resolve every build question from **Answered up front** in `plan.md`. Decide a reversible execution detail and record it under **Decisions made without asking**. If an answer would change the requirement, approach, or non-test file scope, leave the item unticked, record it under **Blocked on**, and end with `→ Next: /b-plan`. When every item is ticked, end with `→ Next: /b-test`.

## Rules

- One breakdown item at a time. Do not batch.
- Before writing framework- or library-specific code from memory, check it against that dependency's official documentation at the version pinned in the project's manifest. If it can't be verified, say so rather than presenting it with unearned confidence.
- If a change leaves code unreachable or unused, follow `Unused code` under **Answered up front** in `plan.md` and record what was deleted or kept.
- **If the knowledge base turns out to be wrong**, stop, write what you found under **Discoveries** in `progress.md` along with the `/b-knowledge` command that would correct it, and tell the user. Do not edit the knowledge base from here. `/b-knowledge` is where the user authors it.
- Do not refactor anything the plan did not ask for, however tempting. If something outside scope is worth fixing, list it under **Noticed** in `progress.md` instead. Don't fix it here, and don't stay silent about it.
- A non-test write outside the scope is reverted and logged under **Scope changes**. Never route around the scope hook with a Bash redirect, `mv`, or `cp`.
- A question that blocks an item goes under `## Blocked on` in `progress.md`, with the item's number. A changed spec ends with `→ Next: /b-plan`.
- Do not edit `plan.md`, except for the staleness check in step 2, which may fix a drifted fact and add `Checked against code`. If the approach is wrong, stop and say so; `/b-plan` re-run will version the old plan.
- An approach dropped partway through an item goes under **Tried and failed** in `progress.md`, with what it touched and why it failed. Read that section before starting an item, and add it to an older `progress.md` that lacks it.
- Each reversible execution decision taken without asking goes under **Decisions made without asking** in `progress.md`, as `.claude/rules/autonomy.md` defines it. Add the section to an older `progress.md` that lacks it.
- In a batch worktree, every question this command would put to the user goes to `sh .claude/scripts/batch-store.sh ask . "<the question>"` instead. When it exits 0, the batch report now carries the question. Stop there and leave the step unfinished. When it exits 1, this is not a batch run, so ask the user as the step says.
- Never write inside `.claude/`.

## Output shape

    ✓ 1. Add ExcelWriter service
    ✓ 2. Wire the export endpoint
    ⏸ 3. Add row-limit guard

    Scope: clean

    → Next: /b-test
