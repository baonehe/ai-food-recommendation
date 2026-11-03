# fix

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a reported defect, proved by a test that fails on the base commit.

## Use when

A reported defect with a reproduction, too large for a hotfix or not urgent. Not when the cause is a missing behavior, which is `feature`.

## Chain

`/b-task` writes the requirement and the plan at once, then `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn`.

## Steps

### In `/b-task`

Go on with step 4, and write the plan in this sitting too, as [the one-sitting plan](../references/one-sitting-plan.md) says.

Reproduce the bug before writing the plan, and record the reproduction in the requirement.

When the project has a verification skill, a skill whose name starts with `verify-` in its skills folder, reproduce on the real surface with it. Invoke it (Skill tool), launch the app, and drive the feature the bug lives in through the entry point the report names. Record the command and its output in the requirement. Without that skill, the reproduction is the failing test alone.

### In `/b-implement`

Commit the failing test before the fix. Record each cause ruled out under Tried and failed in `progress.md`.

### In `/b-test`

Run the new test on the base commit and record that it fails there.

1. Take the base commit from `sh .claude/scripts/base-ref.sh . <task-name>`. If it exits 3, show its message, ask the user which branch this work started from, run `sh .claude/scripts/base-ref.sh --set . <branch>` with the answer, say that `git config --worktree --unset baoos.base` undoes it, and run the command again.
2. List the test files the task added or changed: the paths `sh .claude/scripts/diff-scope.sh . <task-name>` prints that `sh .claude/scripts/test-path.sh <path>` accepts, by exit 0.
3. Check the base out with `sh .claude/scripts/base-worktree.sh add . <task-name> <base-commit>`, which prints the directory, and copy those test files into it. If an earlier run left a copy, `add` exits 1. Run `sh .claude/scripts/base-worktree.sh remove . <task-name>` first.
4. Run the same test command there, write `Failed <n>` from its output under **Base run** in `test-report.md`, and run `sh .claude/scripts/base-worktree.sh remove . <task-name>`.

## Evidence

`test-report.md` shows the new test failing on the base commit and passing on the branch.

## Move out

The cause is a missing behavior, not a broken one. The task goes to `feature`.

## Checks

`test-gate.sh` refuses a fix whose **Base run** records no failing test. The root cause is judgment.

## Summary shape

What was broken, the root cause, the fix, and the test output before and after.

## Related

- [The test command](../commands/b-test.md)
- [The test gate](../scripts/test-gate.sh)
