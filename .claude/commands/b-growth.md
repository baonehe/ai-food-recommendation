---
name: b-growth
description: Show active learning targets and what keeps recurring, from the developer's growth ledger
---

# /b-growth

**A query command.** It runs `growth-report.sh`, prints the output, and stops. It produces no artifact and changes no state. There is nothing here for a later edit to quietly turn into a write.

## Steps

1. Run `sh .claude/scripts/growth-report.sh`.
2. Print its output verbatim.

## Rules

- Never write to the developer layer, `knowledge-base/`, or `.claude/`.
- Reports what recurs. Never diagnoses, never recommends material. The developer draws the conclusion.

## Output shape

    Targets: none
    Recurring: security 3/10 (target, 2 projects, last 2026-08-07), data 2/10 (approaching, 1 project, last 2026-07-20)
    Fading: performance, no 🔴 in the last 5 tasks
    Last 10 tasks:
      2026-08-07  my-project/2026-08-07-add-export
      2026-07-20  my-project/2026-07-20-refactor-auth
      ...
