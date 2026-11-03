# hotfix

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for an urgent bug that writes its requirement and plan in one sitting.

## Use when

An urgent bug with a known reproduction. Not when the fix needs a design choice, which is `fix`.

## Chain

The `/b-hotfix` steps, started by `/b-task` or `/b-hotfix`, then `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn`. A hotfix that `task-size.sh` sizes trivial or small skips `/b-learn` unless asked.

## Steps

### In `/b-task`

Run the steps of `/b-hotfix` with this request. Stop here.

### In `/b-implement`

The first breakdown item writes the test that reproduces the bug.

## Evidence

The reproduction test passes, and the plan names a rollback.

## Move out

The fix needs a design choice. The task moves to `fix`.

## Checks

`plan-gate.sh` refuses a hotfix plan with no test path. `test-path.sh` defines a test path. Whether the fix needs a design choice is judgment.

## Summary shape

The symptom, the cause, the fix, and the rollback.

## Related

- [The hotfix command](../commands/b-hotfix.md)
- [The plan gate](../scripts/plan-gate.sh)
