---
paths:
  - ".claude/**/*.md"
  - "CLAUDE.md"
---

# Writing instructions for agents

- Lead with the action or condition the reader needs. A heading and its first sentence should let an agent choose the next step without scanning the whole file.
- Open a skill description or pointer with the trigger word an agent will search for. Give each branch one trigger, and drop detail the body already states.
- Link to the owner of a rule or command instead of copying it. Name the exact path and section so the pointer survives a new session.
- Keep inline what every branch needs. Move guidance that only some branches reach into a reference file behind a pointer.
- State completion criteria as an observable command result, file, or user decision. Name what to do on failure.
- Give a skill a `## Gotchas` section once it fails in real use. Record each correction there as what the agent assumed and what is true, so the next run reads it before it meets the case.
- Keep always-loaded context small. Put project-specific facts in `knowledge-base/`, task facts in the task folder, and detailed optional guidance in a path-scoped rule or command.
- For each new prohibition, ask whether a positive condition or a check can express it more clearly. Keep an explicit `Never` when it prevents a concrete unsafe action.
- Preserve the existing command vocabulary. Use the leading words that a user or agent will search for, then explain any less familiar term once.
