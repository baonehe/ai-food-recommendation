# perf

Created: 2026-10-18 · Updated: 2026-11-06

The playbook for a measured slowness, judged by one command run before and after the change.

## Use when

A slowness someone measured, or can measure, in one path. Not when nobody can measure it yet, which is `investigation` first.

## Chain

The full chain: `/baozi-task`, `/baozi-plan`, `/baozi-implement`, `/baozi-test`, `/baozi-review`, `/baozi-handover`, and `/baozi-learn`.

## Steps

### In `/baozi-plan`

Name the measurement command and the number it must reach, under **Measurement** in `plan.md`.

### In `/baozi-implement`

Change one thing per attempt, and measure after each. Revert an attempt that moved nothing, and record it under Tried and failed in `progress.md`.

### In `/baozi-test`

Run the plan's measurement command on the base commit and on the branch, and record both numbers.

1. Run the command from **Measurement** in `plan.md` in the `base-worktree.sh` checkout that step 6 of `/baozi-test` makes.
2. Run the same command on the branch.
3. Write both readings under **Measurement** in `test-report.md`, as ``Before `<number>` from `<command>` `` and ``After `<number>` from `<command>` ``.

## Evidence

`test-report.md` shows a before and an after number from the same command.

## Move out

Nobody can measure the slowness. The task becomes an `investigation` first.

## Checks

`plan-gate.sh` refuses a perf plan with an empty **Measurement**. `test-gate.sh` refuses a report missing a number, or one whose two numbers came from different commands. Whether the after number is good enough is judgment.

## Summary shape

The command, the before and after numbers, and the change that moved them.

## Related

- [The test command](../skills/baozi-test/SKILL.md)
- [The test gate](../scripts/test-gate.sh)
