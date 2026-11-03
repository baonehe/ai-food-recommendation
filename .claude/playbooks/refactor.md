# refactor

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for a change to structure that keeps behavior.

## Use when

Structure changes and behavior does not, such as a rename, an extract, or a move. Not when the work fixes a bug or adds behavior, which is `fix` or `feature`.

## Chain

The full chain: `/b-task`, `/b-plan`, `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn`.

## Steps

### In `/b-task`

Go on with step 4, and draft the plan in this sitting too, as [the one-sitting plan](../references/one-sitting-plan.md) says.

### In `/b-plan`

Name the target shape, and what the change deletes. Use the module, interface, deep, shallow, seam, and adapter vocabulary in `../skills/requesting-code-review/review-domains/design.md`. When the refactor deletes tests, name each deleted test and the existing interface test that replaces it under **Replaced tests** as `- Waived: old -> replacement`; the user approves the route with the plan.

### In `/b-implement`

Pin behavior with a test before structure moves. Delete before adding. Move every caller, and leave no compatibility shim. For a rename too wide to land green in one slice, expand, migrate in tested batches, then contract. This is the one exception: keep a temporary compatibility shim during the expand and migrate slices, and remove it in contract.

### In `/b-test`

When **Baseline** in `test-report.md` is empty, measure it on the code before the change. Take the base commit from `sh .claude/scripts/base-ref.sh . <task-name>`. If it exits 3, show its message, ask the user which branch this work started from, run `sh .claude/scripts/base-ref.sh --set . <branch>` with the answer, say that `git config --worktree --unset baoos.base` undoes it, and run the command again. Otherwise check the base out with `sh .claude/scripts/base-worktree.sh add . <task-name> <base-commit>`, which prints the directory. If an earlier run left a copy, `add` exits 1, so run `sh .claude/scripts/base-worktree.sh remove . <task-name>` first. Run the same test command there, write `Tests run <n>` from its output under **Baseline**, and run `remove` again.

## Evidence

Every test passes. The run count is at least the baseline, or the approved plan names every deleted test and its existing interface replacement.

## Move out

The work reveals a bug or a missing behavior. Split it into its own `fix` or `feature` task.

## Checks

`test-gate.sh` refuses a refactor with no baseline. When the run count falls below it, the gate requires an approved `Waived:` row per deleted test and verifies that each replacement test file exists. Whether the new shape reads better is judgment.

## Summary shape

The structure that changed, the test that pinned behavior, and what got deleted.

## Related

- [The test command](../commands/b-test.md)
- [The test gate](../scripts/test-gate.sh)
