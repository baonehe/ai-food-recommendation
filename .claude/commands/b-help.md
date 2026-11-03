---
name: b-help
description: Explain how to use baoOS, propose the next step from the project's state, or record feedback about baoOS
argument-hint: "[question | feedback | report]"
---

# /b-help [question | feedback | report]

Hands the request to the `bao-assistant` agent, which reads the project's real state and answers as a guide. It proposes commands and never runs them.

## Steps

1. Read the argument:
   - none: summarise where the project stands and propose the next step
   - `feedback`: record feedback about baoOS for its maintainer
   - `report`: list the feedback work items in Plane
   - anything else: a question about baoOS
2. Dispatch the `bao-assistant` agent (Agent tool) with the request exactly as given. When this session is already `bao-assistant`, follow its workflow yourself.
3. Relay the agent's answer without changing its proposal. If it stopped because the assistant guide is missing, say so and stop.
4. On a follow-up in the same session, send it to the agent dispatched in step 2 rather than dispatching a new one.

## Rules

- Never run the `/b-*` command the agent proposes. The user runs it.
- Never write inside the project or `.claude/`. A feedback entry goes to Plane as one work item, from what `.claude/scripts/feedback-item.sh` printed, and only after the user has seen it.

## Output shape

    Tasks: 2026-10-07-export-excel is implementing, 2 of 5 breakdown items open.
    Knowledge base: every required page filled.

    → Next: /b-implement 2026-10-07-export-excel. The plan is approved and the breakdown is not done.
