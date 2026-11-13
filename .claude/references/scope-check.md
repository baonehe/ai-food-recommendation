# Scope check

Use this rule for a path that `sh .claude/scripts/scope-check.sh . <task-name>` reports outside the plan's file scope, whether a command runs it directly or through `final-check.sh`.

## Rule

- A test path outside the scope, when this is the only task being built, is allowed. `scope-check.sh` prints a warning for it and still exits 0. Record the path under **Scope changes** in `progress.md`.
- Any other path outside the scope makes `scope-check.sh` exit non-zero. Revert that non-test path, record it under **Scope changes** in `progress.md`, and end with `→ Next: /baozi-plan`.

## Related

- [The scope check script](../scripts/scope-check.sh)
- [The implement command](../skills/baozi-implement/SKILL.md)
- [The debug command](../skills/baozi-implement-debug/SKILL.md)
- [The ship command](../skills/baozi-ship/SKILL.md)
