# visual-parity

Created: 2026-10-18 · Updated: 2026-11-06

The playbook for a change that must leave a UI looking the same, proved by an image diff per screen.

## Use when

A UI must look the same after the change, such as a move to another CSS library or a component migration. Not when the change is meant to look different, which is `feature`, or when it is a few lines of text or style, which is `quick`.

## Chain

The full chain: `/baozi-task`, `/baozi-plan`, `/baozi-implement`, `/baozi-test`, `/baozi-review`, `/baozi-handover`, and `/baozi-learn`.

## Steps

### In `/baozi-plan`

List the screens and the viewport sizes to compare, under **Screens** in `plan.md`. Keep the comparison out of the breakdown. `/baozi-implement` cannot tick an item that only `/baozi-test` runs, so `task-list.sh` would route the task back to `/baozi-implement`.

### In `/baozi-implement`

Never edit a baseline image to make a diff pass.

### In `/baozi-test`

Capture each listed screen on the base commit and on the branch, and compare them by image diff.

1. Find a diff tool on PATH. ImageMagick's `compare -metric AE <base> <branch> null:` prints the differing pixel count on stderr. `pixelmatch <base> <branch> <diff>` prints `different pixels: <n>`. With neither, say so, name both, write no **Visual diff**, and stop. `test-gate.sh` then refuses the task until the comparison runs.
2. In the `base-worktree.sh` checkout that step 6 of `/baozi-test` makes, start the app with the start command in `operations/commands.md`, capture each screen from **Screens** at its size, and stop the app.
3. Start the app on the branch and capture the same screens at the same sizes.
4. Compare each pair, and write one line per screen under **Visual diff** in `test-report.md`, as ``- `<screen>` at <size>: `<n>` differing pixels``.

## Evidence

`test-report.md` shows zero differing pixels for every listed screen.

## Move out

The change is meant to look different. The task becomes a `feature`.

## Checks

`plan-gate.sh` refuses a visual-parity plan with an empty **Screens**. `test-gate.sh` refuses a report with no screen, or a screen with a nonzero diff. Which screens to list is judgment.

## Summary shape

The screens and sizes compared, and the diff count for each.

## Related

- [The test command](../skills/baozi-test/SKILL.md)
- [The test gate](../scripts/test-gate.sh)
