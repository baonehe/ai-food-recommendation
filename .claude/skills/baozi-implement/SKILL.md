---
name: baozi-implement
description: Build a planned task, staying inside the plan's declared file scope
argument-hint: "[task-name]"
---

# /baozi-implement [task-name]

Builds the named task, or the newest task whose next step is `/baozi-implement`.

## Steps

1. Resolve the task: `$ARGUMENTS` if given, otherwise the name `sh .claude/scripts/task-list.sh . --next /baozi-implement` prints. If it exits 1, say so and point at `/baozi-plan`.
2. Run `sh .claude/scripts/plan-gate.sh . <task-name>`, even when `progress.md` exists, since a re-planned task or a changed requirement needs the user's yes again. On failure, print its output verbatim and **stop**.
3. Set up `progress.md`:
   - When it does not exist, run `sh .claude/scripts/task-doc.sh . <task-name> progress` and copy the breakdown of `plan.md` into it as unchecked items.
   - When its **Breakdown** does not list the items of `plan.md`, the task was re-planned. Replace the breakdown with the new items, keep the tick on an item whose text is unchanged, and tell the user which ticked items the new plan dropped.
   - When `plan.md`'s header has `Approved by` set to `trusted` or `continuous`, write under **Decisions made without asking** that this level approved the plan without asking, and that setting the plan back to Draft and running `/baozi-plan` undoes it.
4. Run `sh .claude/scripts/playbook-section.sh <kind> baozi-implement` for the Kind in `plan.md`'s header. It prints the In `/baozi-implement` section of `.claude/playbooks/<kind>.md`, or nothing; follow it for every item. Then read `CONVENTIONS.md` in full, `GLOSSARY.md` when it exists, and every location under **Patterns to mirror** in `plan.md`.
5. For each unchecked breakdown item, in order:
   1. Invoke the `test-driven-development` skill (Skill tool) and write the failing test before the code. Name the test with the project terms in `GLOSSARY.md` when it holds any. Mock only at a system boundary, behind one client per operation.
   2. Write the code for that item and nothing else, after the reuse order under Rules.
   3. Tick the item in `progress.md` once its work is complete.
6. Resolve every build question from **Answered up front** in `plan.md`, and decide a reversible detail and record it under **Decisions made without asking**. When an answer would change the requirement, the approach, or the non-test file scope, leave the item unticked, record it under **Blocked on** with its number, and end with `→ Next: /baozi-plan`.
7. When every item is ticked, simplify the change. Start one `general-purpose` subagent with the Agent tool, in the foreground with a fresh context, never a fork, because a fork inherits this context. Pass `run_in_background: false` on that Agent call, because a call that leaves it out can start as a background task. A coder that the Agent tool started returns to its caller when its turn ends, so a background subagent still running then reports to that caller, and nobody copies its skipped fixes. Ask it to run the `simplify` skill with the argument `<base>..HEAD` through the Skill tool, where `<base>` is the commit `sh .claude/scripts/base-ref.sh --start . <task-name>` prints, the task's start commit that the review range also starts at, so an earlier task's commits on this branch stay out. When it exits 1, use the first field `sh .claude/scripts/base-ref.sh . <task-name>` prints. Ask it to return what it fixed and what it skipped. Tell it to skip any fix that removes input validation at a trust boundary, error handling that prevents data loss, an authorization or security check, or an accessibility attribute, and to list each skipped fix with its reason. Tell it to start no background command and no wait loop, such as `until <check>; do sleep 3; done`, and to run every agent of its own in the foreground, with `run_in_background: false` on each, because a command left running keeps this session's tab working after its turn ends. When it returns, copy those skipped fixes under **Noticed** in `progress.md`. Then run `sh .claude/scripts/scope-check.sh . <task-name>` again, and handle each path it reports as `.claude/references/scope-check.md` says. When the subagent errors or this Claude Code has no `simplify` skill, write `simplify did not run: <reason>` under **Noticed** in `progress.md` and go on. Before the step ends, check that no shell or agent you or the subagent started is still running, and stop any that is.
8. Run `sh .claude/scripts/final-check.sh . <task-name>` once. It prints every problem in the whole change together. Fix them all in one pass, then run it once more.
   - A path outside the scope: handle it as `.claude/references/scope-check.md` says, and record a test path's reason with it. For a reverted path, also untick the item that needs it and write that need under **Blocked on**.
   - A problem still there after the second run: write it under **Blocked on** and stop.
   - A clean run: end with `→ Next: /baozi-test`.

## Rules

- One breakdown item at a time.
- Before new code for an item, take the first option that works. The options, in order: a location under **Patterns to mirror** or a name in the session's code map; the standard library or a platform feature; a dependency the manifest already pins; then the least new code.
- A new dependency changes a manifest file, so it needs the plan's scope. Never add one to save a few lines.
- Check framework- or library-specific code against that dependency's official documentation at the version the project's manifest pins. When you cannot verify it, say so.
- When a change leaves code unreachable or unused, follow `Unused code` under **Answered up front** when present. Otherwise decide a reversible detail within the approved scope or return to `/baozi-plan` if the decision changes it. Record what was deleted or kept.
- **When the knowledge base turns out to be wrong**, stop, write what you found and the `/baozi-knowledge` command that would correct it under **Discoveries** in `progress.md`, and tell the user. Never edit the knowledge base here.
- Refactor nothing the plan did not ask for. List anything outside scope worth fixing under **Noticed** in `progress.md`.
- Never route around the scope hook with a Bash redirect, `mv`, or `cp`.
- Never edit `plan.md`. When the approach is wrong, stop and say so; `/baozi-plan` versions the old plan.
- An approach dropped partway through an item goes under **Tried and failed** with what it touched and why it failed. Read that section before starting an item.
- Add a missing **Tried and failed** section to an older `progress.md`.

## Output shape

    ✓ 1. Add ExcelWriter service
    ✓ 2. Wire the export endpoint
    ⏸ 3. Add row-limit guard

    final-check: clean

    → Next: /baozi-test
