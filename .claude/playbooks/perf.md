# perf

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a measured slowness, judged by one command run before and after the change.

## Use when

A slowness someone measured, or can measure, in one path. Not when nobody can measure it yet, which is `investigation` first.

## Chain

The full chain: `/b-task`, `/b-plan`, `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn`.

## Steps

### In `/b-plan`

Name the measurement command and the number it must reach, under **Measurement** in `plan.md`.

### In `/b-implement`

Change one thing per attempt, and measure after each. Revert an attempt that moved nothing, and record it under Tried and failed in `progress.md`.

### In `/b-test`

Run the plan's measurement command on the base commit and on the branch, and record both numbers.

1. Take the base commit from `sh .claude/scripts/base-ref.sh . <task-name>`. If it exits 3, show its message, ask the user which branch this work started from, run `sh .claude/scripts/base-ref.sh --set . <branch>` with the answer, say that `git config --worktree --unset baoos.base` undoes it, and run the command again.
2. Check the base out with `sh .claude/scripts/base-worktree.sh add . <task-name> <base-commit>`, which prints the directory, and run the command from **Measurement** in `plan.md` there. If an earlier run left a copy, `add` exits 1, so run `sh .claude/scripts/base-worktree.sh remove . <task-name>` first. When the command has run, run `remove` again.
3. Run the same command on the branch.
4. Write both readings under **Measurement** in `test-report.md`, as ``Before `<number>` from `<command>` `` and ``After `<number>` from `<command>` ``.

## Evidence

`test-report.md` shows a before and an after number from the same command.

## Move out

Nobody can measure the slowness. The task becomes an `investigation` first.

## Checks

`plan-gate.sh` refuses a perf plan with an empty **Measurement**. `test-gate.sh` refuses a report missing a number, or one whose two numbers came from different commands. Whether the after number is good enough is judgment.

## Summary shape

The command, the before and after numbers, and the change that moved them.

## Related

- [The test command](../commands/b-test.md)
- [The test gate](../scripts/test-gate.sh)
