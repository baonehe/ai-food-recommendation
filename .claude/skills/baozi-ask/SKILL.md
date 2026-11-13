---
name: baozi-ask
description: Answers, explains, and interviews without building anything. Interviews the user about a plan, decision, or writing until both understand it the same way, explains the last reply again in plain words, drafts a sendable questionnaire from a task's open questions, explains why code is written the way it is from decisions, commits, MRs, tasks, and Plane, or writes one recurring-workflow spec. Use when the user asks to be grilled or interviewed, did not understand the last reply, needs questions sent to someone outside the build, asks why a piece of code is written a certain way, or asks to specify a workflow that repeats.
argument-hint: "[grill | wait-what | questionnaire | why | loop] [arguments]"
---

# /baozi-ask [step] [arguments]

Five ways to answer or ask, none of which builds anything. Each step has its own file.

| Step | Use when | File |
| --- | --- | --- |
| `grill` | The user wants to be interviewed about a plan, decision, or writing | [steps/grill.md](steps/grill.md) |
| `wait-what` | The user did not follow the last reply | [steps/wait-what.md](steps/wait-what.md) |
| `questionnaire` | A task's open questions must go to someone outside the build | [steps/questionnaire.md](steps/questionnaire.md) |
| `why` | The user asks why code is written the way it is | [steps/why.md](steps/why.md) |
| `loop` | The user asks to specify a workflow that repeats | [steps/loop.md](steps/loop.md) |

## Steps

1. Pick the step. When the first word of `$ARGUMENTS` names one, use it, and the rest of `$ARGUMENTS` is that step's argument. Otherwise pick the step from the user's request with the table above, and the whole of `$ARGUMENTS` is its argument. When two steps fit, ask which one.
2. Read the step's file in full and follow it. Where it says `$ARGUMENTS`, use the step's argument from step 1.

## Rules

- Run `loop` only when the user asks for it, by name or in their own words.
