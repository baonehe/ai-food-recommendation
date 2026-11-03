# visual-parity

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a change that must leave a UI looking the same, proved by an image diff per screen.

## Use when

A UI must look the same after the change, such as a move to another CSS library or a component migration. Not when the change is meant to look different, which is `feature`, or when it is a few lines of text or style, which is `quick`.

## Chain

The full chain: `/b-task`, `/b-plan`, `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn`.

## Steps

### In `/b-plan`

List the screens and the viewport sizes to compare, under **Screens** in `plan.md`. Keep the comparison out of the breakdown. `/b-implement` cannot tick an item that only `/b-test` runs, so `task-list.sh` would route the task back to `/b-implement`.

### In `/b-implement`

Never edit a baseline image to make a diff pass.

### In `/b-test`

Capture each listed screen on the base commit and on the branch, and compare them by image diff.

1. Find a diff tool on PATH. ImageMagick's `compare -metric AE <base> <branch> null:` prints the differing pixel count on stderr. `pixelmatch <base> <branch> <diff>` prints `different pixels: <n>`. With neither, say so, name both, write no **Visual diff**, and stop. `test-gate.sh` then refuses the task until the comparison runs.
2. Take the base commit from `sh .claude/scripts/base-ref.sh . <task-name>`. If it exits 3, show its message, ask the user which branch this work started from, run `sh .claude/scripts/base-ref.sh --set . <branch>` with the answer, say that `git config --worktree --unset baoos.base` undoes it, and run the command again.
3. Check the base out with `sh .claude/scripts/base-worktree.sh add . <task-name> <base-commit>`, which prints the directory. If an earlier run left a copy, `add` exits 1, so run `sh .claude/scripts/base-worktree.sh remove . <task-name>` first. Start the app there with the start command in `operations/commands.md`, capture each screen from **Screens** at its size, stop the app, and run `remove` again.
4. Start the app on the branch and capture the same screens at the same sizes.
5. Compare each pair, and write one line per screen under **Visual diff** in `test-report.md`, as ``- `<screen>` at <size>: `<n>` differing pixels``.

## Evidence

`test-report.md` shows zero differing pixels for every listed screen.

## Move out

The change is meant to look different. The task becomes a `feature`.

## Checks

`plan-gate.sh` refuses a visual-parity plan with an empty **Screens**. `test-gate.sh` refuses a report with no screen, or a screen with a nonzero diff. Which screens to list is judgment.

## Summary shape

The screens and sizes compared, and the diff count for each.

## Related

- [The test command](../commands/b-test.md)
- [The test gate](../scripts/test-gate.sh)
