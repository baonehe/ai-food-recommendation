# hotfix

Created: 2026-10-18 · Updated: 2026-11-06

The playbook for an urgent bug that writes its requirement and plan in one sitting.

## Use when

An urgent bug with a known reproduction. Not when the fix needs a design choice, which is `fix`.

## Chain

The `/baozi-hotfix` steps, started by `/baozi-task` or `/baozi-hotfix`, then `/baozi-implement`, `/baozi-test`, `/baozi-review`, `/baozi-handover`, and `/baozi-learn`. A hotfix that `task-size.sh` sizes trivial or small skips `/baozi-learn` unless asked.

## Steps

### In `/baozi-task`

Run the steps of `/baozi-hotfix` with this request. Stop here.

### In `/baozi-implement`

Build the breakdown in the order the **Breakdown** bullet of step 6 in `.claude/skills/baozi-hotfix/SKILL.md` sets.

## Evidence

The reproduction test passes, and the plan names a rollback.

## Move out

The fix needs a design choice. The task moves to `fix`.

## Checks

`plan-gate.sh` refuses a hotfix plan with no test path. `test-path.sh` defines a test path. Whether the fix needs a design choice is judgment.

## Summary shape

The symptom, the cause, the fix, and the rollback.

## Related

- [The hotfix command](../skills/baozi-hotfix/SKILL.md)
- [The plan gate](../scripts/plan-gate.sh)
