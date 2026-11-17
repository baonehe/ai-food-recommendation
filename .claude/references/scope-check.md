# Scope check

Use this rule for a path that `sh .claude/scripts/scope-check.sh . <task-name>` reports outside the plan's file scope, whether a command runs it directly or through `final-check.sh`.

## Rule

- A test path outside the scope, when this is the only task being built, is allowed. `scope-check.sh` prints a warning for it and still exits 0. Record the path under **Scope changes** in `progress.md`.
- Any other path outside the scope makes `scope-check.sh` exit non-zero. Keep the change and run `sh .claude/scripts/scope-extend.sh . <task-name> "<why the change needs it>" <path>...`. It adds each path to the scope list in `plan.md`, records it with the reason under **Scope changes** in `progress.md`, and exits 0. Run `scope-check.sh` again and go on.
- `scope-extend.sh` exits 1 when another task is being built, because the tasks share one working tree. Revert that non-test path, record it under **Scope changes** in `progress.md`, and end with `→ Next: /baozi-plan`.
- `/baozi-review` never runs `scope-extend.sh` and writes nothing in `progress.md`. The reviewer writes each non-test path outside the scope into `review.md` as the 🔴 finding `- [ ] (spec) <path>:1: changed outside the plan's file scope`. `/baozi-fix-review` then keeps the path with `scope-extend.sh` or reverts it, as the bullets above say. Only a coder, a debugger, or `baozi-conductor` widens the scope.
- A path the script prints as `Written outside this task` is an untracked file that the scope guard saw a session outside the task write in this checkout. Leave it as it is, name it once in the report as written outside this task, and ask the user nothing about it. [Written paths](settings.md#written-paths) describes the record.

## Related

- [The scope check script](../scripts/scope-check.sh)
- [The scope extend script](../scripts/scope-extend.sh)
- [The implement command](../skills/baozi-implement/SKILL.md)
- [The debug command](../skills/baozi-debug/SKILL.md)
- [The ship command](../skills/baozi-handover/SKILL.md)
