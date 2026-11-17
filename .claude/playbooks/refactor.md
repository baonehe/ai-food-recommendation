# refactor

Created: 2026-10-18 · Updated: 2026-11-06

The playbook for a change to structure that keeps behavior.

## Use when

Structure changes and behavior does not, such as a rename, an extract, or a move. Not when the work fixes a bug or adds behavior, which is `fix` or `feature`.

## Chain

The full chain: `/baozi-task`, `/baozi-plan`, `/baozi-implement`, `/baozi-test`, `/baozi-review`, `/baozi-handover`, and `/baozi-learn`.

## Steps

### In `/baozi-task`

Go on with step 4, and draft the plan in this sitting too, as [the one-sitting plan](../references/one-sitting-plan.md) says.

### In `/baozi-plan`

Name the target shape, and what the change deletes. Use the module, interface, deep, shallow, seam, and adapter vocabulary under Vocabulary in [the architecture scan](architecture-scan.md). When the refactor deletes tests, name each deleted test and the existing interface test that replaces it under **Replaced tests** as `- Waived: old -> replacement`; the user approves the route with the plan.

### In `/baozi-implement`

Pin behavior with a test before structure moves. Delete before adding. Move every caller, and leave no compatibility shim. For a rename too wide to land green in one slice, expand, migrate in tested batches, then contract. A temporary compatibility shim then stays through the expand and migrate slices, and contract removes it.

### In `/baozi-test`

When **Baseline** in `test-report.md` is empty, run the same test command in the `base-worktree.sh` checkout that step 6 of `/baozi-test` makes, and write `Tests run <n>` from its output under **Baseline**.

When the run count falls below Baseline, copy the approved plan's **Replaced tests** entries into **Replaced tests** in `test-report.md` without `Waived:`, as execution evidence. **Checks** says what `test-gate.sh` refuses.

## Evidence

Every test passes. The run count is at least the baseline, or the approved plan names every deleted test and its existing interface replacement.

## Move out

The work reveals a bug or a missing behavior. Split it into its own `fix` or `feature` task.

## Checks

`test-gate.sh` refuses a refactor with no baseline. When the run count falls below it, the gate requires an approved `Waived:` row per deleted test and verifies that each replacement test file exists. Whether the new shape reads better is judgment.

## Summary shape

The structure that changed, the test that pinned behavior, and what got deleted.

## Related

- [The test command](../skills/baozi-test/SKILL.md)
- [The test gate](../scripts/test-gate.sh)
