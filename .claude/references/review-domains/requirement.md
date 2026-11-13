---
name: requirement
triggers: always
knowledge-refs:
---

# Requirement

Read the task's `requirement.md` in full on every review, alongside the whole change and any `plan.md` or `test-report.md` evidence. Number its lines with `nl -ba` so each finding can quote the exact requirement line that sets the expected behaviour. An unrequested addition is checked against the nearest acceptance criterion or Out of scope line; when neither covers it, quote the nearest scope line and state that the new behaviour has no agreed criterion.

## Blocking 🔴

- Is an agreed behaviour missing entirely? Quote its line in `requirement.md`, name the changed `file:line` where it should be fulfilled, and state the input or state that fails.
- Is an agreed behaviour only partly implemented or implemented with the wrong result? Quote the line and name the concrete case that goes wrong.

## Should fix 🟡

- Did the change add visible behaviour the requirement did not request? Quote the closest requirement or Out of scope line and name the added `file:line`. Keep this 🟡 unless it also causes a concrete failure or violates an explicit exclusion, which is 🔴.

## Rules

- Every finding quotes a line from the task's `requirement.md` and cites its line number, then cites the changed code's `file:line`.
- Do not treat a vague sentence as a license to invent an acceptance criterion. Name the gap for `/baozi-task` or `/baozi-plan`.
- A recorded standard or a more specific criterion overrides a general design preference.
