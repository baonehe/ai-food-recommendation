---
name: b-implement
description: Build a planned task, staying inside the plan's declared file scope
argument-hint: "[task-name]"
---

# /b-implement [task-name]

Builds the named task, or the newest task that has a plan.

## Steps

1. Resolve the task: the argument (`$ARGUMENTS`) if given, otherwise the newest `planned` or `implementing` entry from `sh .claude/scripts/task-list.sh .`. If there is none, say so and point at `/b-plan`.
2. Run `sh .claude/scripts/plan-gate.sh . <task-name>`, even when `progress.md` exists. A re-planned task or a changed requirement needs the user's yes again. On failure, print its output verbatim and **stop**.
3. If `progress.md` does not exist, copy `.claude/templates/task-lifecycle/progress.md` into the task folder, substituting `{{SLUG}}`, `{{DATE}}`, and `{{START}}` (the output of `git rev-parse HEAD`, the commit the work starts from), and copy the breakdown from `plan.md` into it as unchecked items. If it exists and its **Breakdown** does not list the items of `plan.md`, the task was re-planned. Replace the breakdown with the new plan's items, keep the tick on an item whose text is unchanged, and tell the user which ticked items the new plan no longer has. When the header of `plan.md` has `Approved by` set to `trusted` or `continuous`, write a line under **Decisions made without asking** in `progress.md`: that level approved this plan without asking, and setting the plan back to Draft and running `/b-plan` undoes it.
4. First run `sh .claude/scripts/playbook-section.sh <kind> b-implement` for the Kind in the header of `plan.md`. It prints the In `/b-implement` section of `.claude/playbooks/<kind>.md`, or nothing when there is none. Follow what it prints for every item. Then read `CONVENTIONS.md` in full, `GLOSSARY.md` when it exists, and every location under **Patterns to mirror** in `plan.md`.
5. For each unchecked breakdown item, in order: a. Invoke the `test-driven-development` skill (Skill tool). Write the failing test before the code. Name the test with the project terms in `GLOSSARY.md`; skip this naming rule when the glossary holds no term entry. Mock only at a system boundary, behind one client per operation. b. Write the code for that item and nothing else. c. Tick the item in `progress.md` once its work is complete.
6. Resolve every build question from **Answered up front** in `plan.md`. Decide a reversible execution detail and record it under **Decisions made without asking**. If an answer would change the requirement, approach, or non-test file scope, leave the item unticked, record it under **Blocked on**, and end with `→ Next: /b-plan`.
7. When every item is ticked, run `sh .claude/scripts/final-check.sh . <task-name>` once. It checks the whole change for paths outside the scope, the project's lint and module boundary commands, writing and markdownlint findings in added Markdown lines, and a changed Markdown file whose `Updated` date is not today, and prints every problem together. Fix them all in one pass, then run it once more.
   - A test path outside the scope, when this is the only task being built: record its path and reason under **Scope changes** in `progress.md`.
   - Any other path outside the scope: revert it, record it under **Scope changes**, untick the item that needs it, write that need under **Blocked on**, and end with `→ Next: /b-plan`.
   - A problem still there after the second run: write it under **Blocked on** and stop.
   - A clean run: end with `→ Next: /b-test`.

## Rules

- One breakdown item at a time. Do not batch.
- Before writing framework- or library-specific code from memory, check it against that dependency's official documentation at the version pinned in the project's manifest. If it can't be verified, say so rather than presenting it with unearned confidence.
- If a change leaves code unreachable or unused, follow `Unused code` under **Answered up front** in `plan.md` and record what was deleted or kept.
- **If the knowledge base turns out to be wrong**, stop, write what you found under **Discoveries** in `progress.md` along with the `/b-knowledge` command that would correct it, and tell the user. Do not edit the knowledge base from here. `/b-knowledge` is where the user authors it.
- Do not refactor anything the plan did not ask for, however tempting. If something outside scope is worth fixing, list it under **Noticed** in `progress.md` instead. Don't fix it here, and don't stay silent about it.
- A non-test write outside the scope is reverted and logged under **Scope changes**. Never route around the scope hook with a Bash redirect, `mv`, or `cp`.
- A question that blocks an item goes under `## Blocked on` in `progress.md`, with the item's number. A changed spec ends with `→ Next: /b-plan`.
- Do not edit `plan.md`. If the approach is wrong, stop and say so; `/b-plan` re-run will version the old plan.
- An approach dropped partway through an item goes under **Tried and failed** in `progress.md`, with what it touched and why it failed. Read that section before starting an item, and add it to an older `progress.md` that lacks it.
- Each reversible execution decision taken without asking goes under **Decisions made without asking** in `progress.md`, as `.claude/rules/autonomy.md` defines it. Add the section to an older `progress.md` that lacks it.
- Never write inside `.claude/`.

## Output shape

    ✓ 1. Add ExcelWriter service
    ✓ 2. Wire the export endpoint
    ⏸ 3. Add row-limit guard

    final-check: clean

    → Next: /b-test
