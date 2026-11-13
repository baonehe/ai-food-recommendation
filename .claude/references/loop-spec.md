# Loop specification

Use these terms only for a workflow that repeats.

## Vocabulary

- **Trigger**: the observable event or condition that starts one iteration, including its input. A schedule names its timezone and missed-run behaviour.
- **Brief**: the bounded instructions and context one iteration receives: objective, sources, constraints, expected output, and limits.
- **Checkpoint**: the observable test at the end of an iteration that chooses repeat, stop, or escalate.
- **Push right**: the action that advances accepted output to its next owner, state, or workflow instead of starting another iteration.

## Spec shape

```markdown
# Loop: <name>

> [!SUCCESS] Agreed
> Created `<date>` · Updated `<date>`

## Outcome

## Trigger

## Brief

## Steps

## Checkpoint

## Push right

## Stop and escalation

## Ownership

## Evidence

## Out of scope
```

## Done

The spec is done when an implementer can build or configure it without asking a question. It names exact inputs, commands or actions, paths, outputs, ownership, state transitions, retry limits, stop conditions, failure escalation, and observable evidence. Its trigger can be detected, its checkpoint can be evaluated, and its push-right destination exists. No placeholder or unresolved choice remains.

## Related

- [The loop step of `/baozi-ask`](../skills/baozi-ask/steps/loop.md)
- [The interview rules](task-interview.md)
