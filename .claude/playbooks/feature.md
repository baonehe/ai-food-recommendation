# feature

Created: 2026-10-18 · Updated: 2026-10-31

The playbook for new or changed behavior, run through the full chain.

## Use when

New or changed behavior. Not when the request changes no behavior, which is `refactor`, or when it repairs behavior that used to work, which is `fix`.

## Chain

The full chain: `/b-task`, `/b-plan`, `/b-implement`, `/b-test`, `/b-review`, `/b-ship`, and `/b-learn`.

## Steps

### In `/b-task`

Go on with step 4, and draft the plan in this sitting too, as [the one-sitting plan](../references/one-sitting-plan.md) says.

### In `/b-plan`

Name the data shape before any logic, such as a state machine in place of loose flags.

## Evidence

Each acceptance criterion in the requirement has a passing test.

## Move out

The request changes no behavior. The task goes to `refactor`.

## Checks

Judgment only. No script can tell whether a data shape is right.

## Summary shape

What was built, the data shape and why, and the open decisions.

## Related

- [The plan command](../commands/b-plan.md)
- [The refactor playbook](refactor.md)
